-- Accounts waiting for approval (ADR 0004).
--
-- With ACCOUNT_APPROVAL on, a new user may only sign in until an admin
-- approves the account; approved_at is NULL until then. Everyone who has
-- an account already counts as approved, from the day they signed up.
-- The partial index serves the admins' list of accounts waiting.
--
-- Declining sets declined_at, which approving then refuses, and only
-- afterwards deletes the user; both check the user's row, so of two
-- admins deciding at once only one wins. declined_identities keeps the
-- identity, so that a token the provider issued before cannot create the
-- user anew. Registering again at the provider gives a new identity.

ALTER TABLE users
    ADD COLUMN approved_at timestamptz,
    ADD COLUMN declined_at timestamptz,
    ADD CONSTRAINT users_approved_or_declined CHECK (approved_at IS NULL OR declined_at IS NULL);

UPDATE users SET approved_at = created_at;

CREATE INDEX users_waiting_for_approval ON users (created_at) WHERE approved_at IS NULL;

CREATE TABLE declined_identities (
    issuer      text        NOT NULL CHECK (length(issuer) BETWEEN 1 AND 2048),
    subject     text        NOT NULL CHECK (length(subject) BETWEEN 1 AND 255),
    declined_at timestamptz NOT NULL DEFAULT now(),
    created_at  timestamptz NOT NULL DEFAULT now(),
    updated_at  timestamptz NOT NULL DEFAULT now(),
    PRIMARY KEY (issuer, subject)
);
