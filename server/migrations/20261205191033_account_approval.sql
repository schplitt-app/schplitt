-- Accounts waiting for approval (ADR 0004).
--
-- With ACCOUNT_APPROVAL on, a new user may only sign in until an admin
-- approves the account; approved_at is NULL until then. Everyone who has
-- an account already counts as approved, from the day they signed up.
-- The partial index serves the admins' list of accounts waiting.

ALTER TABLE users ADD COLUMN approved_at timestamptz;

UPDATE users SET approved_at = created_at;

CREATE INDEX users_waiting_for_approval ON users (created_at) WHERE approved_at IS NULL;
