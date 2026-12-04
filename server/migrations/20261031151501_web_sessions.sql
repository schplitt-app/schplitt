-- Web sessions (ADR 0011): the browser keeps a random token in an httpOnly
-- cookie; only its SHA-256 hash is stored, like invite tokens. A session
-- ends when it has not been used for the idle timeout or when it reaches
-- expires_at, whichever comes first. The server deletes ended sessions
-- regularly.

CREATE TABLE web_sessions (
    id           uuid        PRIMARY KEY DEFAULT uuidv7(),
    token_hash   bytea       NOT NULL UNIQUE CHECK (length(token_hash) = 32),
    user_id      uuid        NOT NULL REFERENCES users (id) ON DELETE CASCADE,
    -- The provider's ID token, sent back as a hint when signing out there.
    id_token     text        NOT NULL CHECK (length(id_token) BETWEEN 1 AND 16384),
    last_seen_at timestamptz NOT NULL DEFAULT now(),
    expires_at   timestamptz NOT NULL,
    created_at   timestamptz NOT NULL DEFAULT now(),
    updated_at   timestamptz NOT NULL DEFAULT now(),
    CHECK (expires_at > created_at)
);
CREATE INDEX web_sessions_user_id_idx ON web_sessions (user_id);
