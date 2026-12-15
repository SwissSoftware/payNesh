-- Registration service (change add-registration-and-trial, design D3, D5, D9). signup.sh on the host reads and
-- updates registration, known_code and hosted_business with psql; everything else belongs to this service.

-- submitted -> confirmed -> provisioning -> ready; confirmed <-> waiting; provisioning -> failed; submitted -> expired
CREATE TABLE registration (
    id                 BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    code               VARCHAR(30)  NOT NULL CHECK (code ~ '^[a-z][a-z0-9-]{2,29}$'),
    business_name      VARCHAR(80)  NOT NULL,
    contact_name       VARCHAR(80)  NOT NULL,
    -- Lower case, so that an address is found again however it is written.
    email              VARCHAR(254) NOT NULL CHECK (email = lower(email)),
    phone              VARCHAR(30),
    language           VARCHAR(2)   NOT NULL CHECK (language IN ('en', 'de', 'fr', 'it', 'es')),
    terms_version      VARCHAR(40)  NOT NULL,
    terms_accepted_at  TIMESTAMPTZ  NOT NULL,
    status             VARCHAR(12)  NOT NULL DEFAULT 'submitted' CHECK (status IN
                           ('submitted', 'expired', 'confirmed', 'waiting', 'provisioning', 'ready', 'failed')),
    -- SHA-256 (hex) of the token in the confirmation link.
    token_hash         CHAR(64)     NOT NULL UNIQUE,
    submitted_at       TIMESTAMPTZ  NOT NULL,
    confirmed_at       TIMESTAMPTZ,
    -- Argon2id hash of the chosen admin PIN; only from the confirmation until the installation is ready.
    pin_hash           VARCHAR(200),
    -- Tries of the current round; the second failure sets "failed".
    attempts           INTEGER      NOT NULL DEFAULT 0,
    -- Rounds that ended in "failed", so that each one is reported once.
    failures           INTEGER      NOT NULL DEFAULT 0,
    failure_reason     VARCHAR(500),
    ready_at           TIMESTAMPTZ,
    CONSTRAINT registration_pin_hash_only_while_needed CHECK (
        CASE WHEN status IN ('confirmed', 'waiting', 'provisioning', 'failed') THEN pin_hash IS NOT NULL
             ELSE pin_hash IS NULL END)
);

-- A code is reserved by every registration that has not expired, and an address has at most one of them.
CREATE UNIQUE INDEX registration_code_reserved ON registration (code) WHERE status <> 'expired';
CREATE UNIQUE INDEX registration_email_once ON registration (email) WHERE status <> 'expired';

-- Codes of all businesses on the server, also of those created by hand or deleted; mirrored by signup.sh.
CREATE TABLE known_code (
    code VARCHAR(30) PRIMARY KEY
);

-- Plan and state of every business; mirrored by signup.sh from the registry, which is the source of truth.
CREATE TABLE hosted_business (
    code                 VARCHAR(30) PRIMARY KEY,
    plan                 VARCHAR(10) NOT NULL CHECK (plan IN ('trial', 'licensed')),
    valid_until          DATE,
    state                VARCHAR(12) NOT NULL,
    -- Raising it makes the links sent so far invalid.
    license_link_version INTEGER     NOT NULL DEFAULT 1
);

CREATE TABLE licence_request (
    id                 BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    code               VARCHAR(30)   NOT NULL REFERENCES hosted_business (code) ON DELETE CASCADE,
    billing_name       VARCHAR(120)  NOT NULL,
    billing_address    VARCHAR(300)  NOT NULL,
    contact            VARCHAR(200)  NOT NULL,
    message            VARCHAR(1000),
    language           VARCHAR(2)    NOT NULL,
    status             VARCHAR(6)    NOT NULL DEFAULT 'open' CHECK (status IN ('open', 'closed')),
    -- Plan when the request was sent; the request is closed when a licence with other values is active.
    plan_before        VARCHAR(10)   NOT NULL,
    valid_until_before DATE,
    created_at         TIMESTAMPTZ   NOT NULL,
    updated_at         TIMESTAMPTZ   NOT NULL,
    updates            INTEGER       NOT NULL DEFAULT 0
);
CREATE UNIQUE INDEX licence_request_one_open ON licence_request (code) WHERE status = 'open';

-- E-mails to send (design D9). After sending, only the key stays, so that nothing is sent twice.
CREATE TABLE outbox (
    id              BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    dedup_key       VARCHAR(200) NOT NULL UNIQUE,
    -- The registration this e-mail belongs to; its personal data goes with it.
    registration_id BIGINT REFERENCES registration (id) ON DELETE CASCADE,
    recipient       VARCHAR(254),
    subject         VARCHAR(250),
    body            TEXT,
    created_at      TIMESTAMPTZ  NOT NULL,
    next_attempt_at TIMESTAMPTZ  NOT NULL,
    attempts        INTEGER      NOT NULL DEFAULT 0,
    sent_at         TIMESTAMPTZ,
    given_up_at     TIMESTAMPTZ
);
CREATE INDEX outbox_due ON outbox (next_attempt_at) WHERE sent_at IS NULL AND given_up_at IS NULL;
