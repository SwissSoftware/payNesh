-- Plan of a hosted business (change add-registration-and-trial, design D5). Written only by the operator's scripts
-- (deploy/cloud/tenant.sh). At most one row; an on-site installation has none, and no row means no plan and no hints.
CREATE TABLE installation_license (
    id          SMALLINT PRIMARY KEY DEFAULT 1 CHECK (id = 1),
    plan        VARCHAR(10) NOT NULL CHECK (plan IN ('trial', 'licensed')),
    -- Last day the installation may be used, inclusive; NULL means unlimited, which only a licence can be.
    valid_until DATE,
    -- Personal page for requesting a licence, or NULL if the server offers none.
    license_url VARCHAR(500),
    CONSTRAINT installation_license_trial_ends CHECK (plan <> 'trial' OR valid_until IS NOT NULL)
);
