-- Business language (change add-multilanguage-support, design D1, D2, D6).

ALTER TABLE installation_settings
    ADD COLUMN language VARCHAR(2) NOT NULL DEFAULT 'de' CHECK (language IN ('en', 'de', 'fr', 'it', 'es'));

-- Issued invoices keep the language they were issued in; so far they were rendered in German. The service always
-- sets the language when issuing.
ALTER TABLE invoice
    ADD COLUMN language VARCHAR(2) NOT NULL DEFAULT 'de' CHECK (language IN ('en', 'de', 'fr', 'it', 'es'));

-- Existing installations move from English to German: terms still equal to the English defaults of their template
-- get the German defaults, renamed terms stay (spec business-features, "Configurable terms"; design D5). Custom uses
-- the Event/Restaurant defaults.
UPDATE installation_settings SET
    term_waiter = CASE WHEN term_waiter = 'Waiter' THEN 'Kellner' ELSE term_waiter END,
    term_items  = CASE WHEN term_items = 'Menu' THEN 'Menü' ELSE term_items END,
    term_send   = CASE WHEN term_send = 'Send' THEN 'Senden' ELSE term_send END
WHERE template IN ('event', 'restaurant', 'custom');

UPDATE installation_settings SET
    term_waiter = CASE WHEN term_waiter = 'Staff' THEN 'Mitarbeiter' ELSE term_waiter END,
    term_items  = CASE WHEN term_items = 'Services' THEN 'Leistungen' ELSE term_items END,
    term_send   = CASE WHEN term_send = 'Confirm' THEN 'Bestätigen' ELSE term_send END
WHERE template = 'salon';

UPDATE installation_settings SET
    term_waiter = CASE WHEN term_waiter = 'Staff' THEN 'Mitarbeiter' ELSE term_waiter END,
    term_items  = CASE WHEN term_items = 'Menu' THEN 'Menü' ELSE term_items END,
    term_send   = CASE WHEN term_send = 'Sell' THEN 'Verkaufen' ELSE term_send END
WHERE template = 'counter';

ALTER TABLE installation_settings
    ALTER COLUMN term_waiter SET DEFAULT 'Kellner',
    ALTER COLUMN term_items SET DEFAULT 'Menü',
    ALTER COLUMN term_send SET DEFAULT 'Senden';
