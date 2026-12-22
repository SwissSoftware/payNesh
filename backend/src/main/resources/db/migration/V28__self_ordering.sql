-- Self-ordering with online payment (change self-ordering). Every default keeps existing installations behaving as
-- before: the feature is off, all existing orders are staff orders, and nothing waits for payment.

-- Feature and payment provider credentials (design D3, D11). The secret is write-only in the API.
ALTER TABLE installation_settings
    ADD COLUMN feature_self_ordering BOOLEAN      NOT NULL DEFAULT FALSE,
    ADD COLUMN payment_provider      VARCHAR(10)  NULL CHECK (payment_provider IN ('payrexx')),
    ADD COLUMN payment_instance      VARCHAR(80)  NULL,
    ADD COLUMN payment_secret        VARCHAR(200) NULL,
    -- Business QR code for ordering without tables (design D8). The volatile default gives the row its own token.
    ADD COLUMN guest_token           VARCHAR(32)  NOT NULL DEFAULT replace(gen_random_uuid()::text, '-', '');

CREATE UNIQUE INDEX installation_settings_guest_token_uq ON installation_settings (guest_token);

-- Table QR codes (design D8). Existing tables each get their own token; new tokens come from SecureRandom in Java,
-- the default only covers rows inserted without one.
ALTER TABLE dining_table
    ADD COLUMN qr_token VARCHAR(32) NOT NULL DEFAULT replace(gen_random_uuid()::text, '-', '');

CREATE UNIQUE INDEX dining_table_qr_token_uq ON dining_table (qr_token);

-- Order lifecycle before "sent" (design D1). Guest orders wait for payment and either become sent on capture or
-- expire; staff orders are sent at once as before.
ALTER TABLE orders
    ADD COLUMN source     VARCHAR(5)  NOT NULL DEFAULT 'staff' CHECK (source IN ('staff', 'guest')),
    ADD COLUMN guest_name VARCHAR(40) NULL,
    ADD COLUMN created_at TIMESTAMPTZ NULL,
    ADD COLUMN guest_key  VARCHAR(32) NULL,
    ADD COLUMN expires_at TIMESTAMPTZ NULL,
    -- The Idempotency-Key of the guest's submit, so a repeated submit finds its order (design D6). The staff
    -- idempotency table is scoped per staff member and cannot hold guest keys.
    ADD COLUMN submit_key VARCHAR(100) NULL;

UPDATE orders SET created_at = sent_at;

ALTER TABLE orders
    -- The default keeps inserts of older code working after a rollback (migration plan, step 4).
    ALTER COLUMN created_at SET NOT NULL,
    ALTER COLUMN created_at SET DEFAULT now(),
    ALTER COLUMN sent_by DROP NOT NULL,
    ALTER COLUMN sent_at DROP NOT NULL,
    ALTER COLUMN status TYPE VARCHAR(15),
    DROP CONSTRAINT orders_status_check,
    ADD CONSTRAINT orders_status_check CHECK (status IN ('pending_payment', 'expired', 'sent', 'voided')),
    -- Staff orders have a staff member, guest orders never.
    ADD CONSTRAINT orders_source_sent_by_check CHECK ((source = 'staff') = (sent_by IS NOT NULL)),
    -- Only guest orders have a guest key, and every guest order has one.
    ADD CONSTRAINT orders_source_guest_key_check CHECK ((source = 'guest') = (guest_key IS NOT NULL)),
    -- Sent and voided orders always have their time sent (the time of capture for guest orders).
    ADD CONSTRAINT orders_sent_at_check CHECK (status IN ('pending_payment', 'expired') OR sent_at IS NOT NULL);

CREATE UNIQUE INDEX orders_guest_key_uq ON orders (guest_key) WHERE guest_key IS NOT NULL;
CREATE UNIQUE INDEX orders_submit_key_uq ON orders (submit_key) WHERE submit_key IS NOT NULL;
-- The expiry job (design D12).
CREATE INDEX orders_pending_expiry_idx ON orders (status, expires_at) WHERE status = 'pending_payment';

-- One payment at the provider per guest order (design D3).
CREATE TABLE payment (
    id            BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    order_id      BIGINT       NOT NULL UNIQUE REFERENCES orders (id),
    provider      VARCHAR(10)  NOT NULL CHECK (provider IN ('payrexx')),
    provider_ref  VARCHAR(80)  NOT NULL UNIQUE,
    status        VARCHAR(10)  NOT NULL CHECK (status IN ('open', 'captured', 'failed', 'cancelled', 'expired')),
    amount_rappen BIGINT       NOT NULL CHECK (amount_rappen > 0),
    currency      CHAR(3)      NOT NULL,
    payment_url   VARCHAR(500) NOT NULL,
    created_at    TIMESTAMPTZ  NOT NULL,
    updated_at    TIMESTAMPTZ  NOT NULL
);

-- Stock reserved by orders waiting for payment (design D5). Available stock = stock_qty - SUM(qty).
CREATE TABLE stock_reservation (
    order_id     BIGINT  NOT NULL REFERENCES orders (id) ON DELETE CASCADE,
    menu_item_id BIGINT  NOT NULL REFERENCES menu_item (id) ON DELETE CASCADE,
    qty          INTEGER NOT NULL CHECK (qty > 0),
    PRIMARY KEY (order_id, menu_item_id)
);

CREATE INDEX stock_reservation_item_idx ON stock_reservation (menu_item_id);

-- Sales of guest orders have no staff member (design D5).
ALTER TABLE stock_movement ALTER COLUMN staff_id DROP NOT NULL;
