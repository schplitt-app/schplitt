-- AI agents (ADR 0012): what they may do, which ones a user let in, and
-- the keys of clients that cannot sign in with OAuth.
--
-- An AI agent acts for a user, at most as far as the user and the group
-- allow, and never further than the user may themselves. The levels:
--   none      sees nothing
--   read      reads groups, entries and balances
--   add       also records expenses and payments
--   edit_own  also changes the entries the user recorded or paid
--   edit_all  also changes those of others, where the group lets the user

-- Users and groups start at `add`: agents read and record, but change
-- nothing until someone allows more.

-- The owners' limit for the whole group, for everyone in it.
ALTER TABLE groups
    ADD COLUMN ai_access text NOT NULL DEFAULT 'add'
        CHECK (ai_access IN ('none', 'read', 'add', 'edit_own', 'edit_all'));

-- The user's own limit for all their agents.
ALTER TABLE users
    ADD COLUMN ai_access text NOT NULL DEFAULT 'add'
        CHECK (ai_access IN ('none', 'read', 'add', 'edit_own', 'edit_all'));

-- AI apps that signed in for a user. Any app may register with the
-- identity provider; it reaches the user's data only once the user
-- approved it in Schplitt, which is what stops an app that lured them
-- into signing in. `origin` is where the provider sends the app's tokens,
-- the part users can check; `name` is what the app calls itself.
CREATE TABLE agent_apps (
    id           uuid        PRIMARY KEY DEFAULT uuidv7(),
    user_id      uuid        NOT NULL REFERENCES users (id) ON DELETE CASCADE,
    client_id    text        NOT NULL CHECK (length(client_id) BETWEEN 1 AND 2048),
    name         text        NOT NULL CHECK (length(name) BETWEEN 1 AND 200),
    origin       text        CHECK (length(origin) BETWEEN 1 AND 255),
    status       text        NOT NULL DEFAULT 'pending'
                             CHECK (status IN ('pending', 'approved', 'rejected')),
    last_used_at timestamptz,
    created_at   timestamptz NOT NULL DEFAULT now(),
    updated_at   timestamptz NOT NULL DEFAULT now(),
    UNIQUE (user_id, client_id)
);

-- Keys a user makes for clients without OAuth, such as a local model.
-- Only their hash is stored; they end at `expires_at` or when revoked.
CREATE TABLE agent_keys (
    id           uuid        PRIMARY KEY DEFAULT uuidv7(),
    user_id      uuid        NOT NULL REFERENCES users (id) ON DELETE CASCADE,
    name         text        NOT NULL CHECK (length(name) BETWEEN 1 AND 100),
    token_hash   bytea       NOT NULL UNIQUE CHECK (length(token_hash) = 32),
    expires_at   timestamptz NOT NULL,
    revoked_at   timestamptz,
    last_used_at timestamptz,
    created_at   timestamptz NOT NULL DEFAULT now(),
    updated_at   timestamptz NOT NULL DEFAULT now(),
    CHECK (expires_at > created_at)
);

CREATE INDEX agent_keys_user_id_idx ON agent_keys (user_id);

-- The activity log keeps the group's limit with its other settings. It
-- names it only when it is not the default `add`, which older snapshots
-- stand for, so existing groups' next save is no news.
CREATE OR REPLACE FUNCTION group_snapshot(group_id uuid) RETURNS jsonb
LANGUAGE sql STABLE AS $$
    SELECT jsonb_build_object(
        'name', g.name,
        'base_currency', g.base_currency,
        'members_can_invite', g.members_can_invite,
        'members_can_manage_members', g.members_can_manage_members,
        'members_can_edit_all_entries', g.members_can_edit_all_entries)
        || CASE WHEN g.ai_access = 'add' THEN '{}'::jsonb
                ELSE jsonb_build_object('ai_access', g.ai_access) END
    FROM groups g WHERE g.id = group_snapshot.group_id
$$;
