-- Optional stock keeping per menu item (change add-optional-inventory, design D1). Everything defaults to off and
-- untracked, so existing installations behave as before.

ALTER TABLE installation_settings
    ADD COLUMN feature_inventory BOOLEAN NOT NULL DEFAULT FALSE;

-- Stock in whole pieces (spec inventory, "Stock values"). A tracked item always has a stock; an untracked item keeps
-- its last values, which are ignored until tracking is turned on again with a new starting stock.
ALTER TABLE menu_item
    ADD COLUMN stock_tracked BOOLEAN NOT NULL DEFAULT FALSE,
    ADD COLUMN stock_qty     INTEGER NULL CONSTRAINT menu_item_stock_qty_range CHECK (stock_qty BETWEEN 0 AND 99999),
    ADD COLUMN stock_min     INTEGER NULL CONSTRAINT menu_item_stock_min_range CHECK (stock_min BETWEEN 0 AND 99999),
    ADD CONSTRAINT menu_item_tracked_has_stock CHECK (NOT stock_tracked OR stock_qty IS NOT NULL);

-- Append-only journal of every stock change (spec inventory, "Movement journal"). The item name is copied so entries
-- survive renames and deletions of the item.
CREATE TABLE stock_movement (
    id            BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    created_at    TIMESTAMPTZ  NOT NULL,
    menu_item_id  BIGINT       NULL REFERENCES menu_item (id) ON DELETE SET NULL,
    item_name     VARCHAR(80)  NOT NULL,
    kind          VARCHAR(7)   NOT NULL CHECK (kind IN ('start', 'receipt', 'count', 'sale', 'cancel')),
    delta         INTEGER      NOT NULL,
    stock_after   INTEGER      NOT NULL CHECK (stock_after BETWEEN 0 AND 99999),
    staff_id      BIGINT       NOT NULL REFERENCES staff (id),
    note          VARCHAR(140) NULL,
    order_id      BIGINT       NULL REFERENCES orders (id),
    order_line_id BIGINT       NULL REFERENCES order_line (id)
);

CREATE INDEX stock_movement_created_idx ON stock_movement (created_at);
CREATE INDEX stock_movement_item_idx ON stock_movement (menu_item_id, created_at);
-- Restocking looks up the sale and cancellations of one order and item (design D3).
CREATE INDEX stock_movement_order_idx ON stock_movement (order_id, menu_item_id) WHERE order_id IS NOT NULL;
