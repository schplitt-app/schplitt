-- Where a user wants to be paid back (ADR 0011): a PayPal.Me name, an IBAN
-- with an optional account holder, and a Wero contact, all optional. Read
-- only on request by current co-members; deleted with the user. A row
-- holds at least one of them; clearing the last deletes it.
CREATE TABLE payment_details (
    user_id        uuid        PRIMARY KEY REFERENCES users (id) ON DELETE CASCADE,
    paypal_me      text        CHECK (paypal_me ~ '^[A-Za-z0-9]{1,20}$'),
    iban           text        CHECK (iban ~ '^[A-Z]{2}[0-9]{2}[A-Z0-9]{11,30}$'),
    account_holder text        CHECK (length(account_holder) BETWEEN 1 AND 70),
    -- An international phone number (E.164) or an e-mail address.
    wero           text        CHECK (
        wero ~ '^\+[1-9][0-9]{6,14}$'
        OR (length(wero) <= 254 AND wero ~ '^[^@\s]+@[^@\s]+\.[^@\s]+$')
    ),
    created_at     timestamptz NOT NULL DEFAULT now(),
    updated_at     timestamptz NOT NULL DEFAULT now(),
    CHECK (account_holder IS NULL OR iban IS NOT NULL),
    CHECK (paypal_me IS NOT NULL OR iban IS NOT NULL OR wero IS NOT NULL)
);
