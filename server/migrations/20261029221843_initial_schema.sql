-- Initial schema: users, groups with members and invites, categories,
-- expenses with shares, and settlements.
--
-- Conventions (see the db-migration skill):
-- * IDs are UUIDv7. Clients may create them offline (ADR 0006); otherwise
--   PostgreSQL generates them with uuidv7().
-- * Amounts are bigint minor units plus an ISO 4217 code (ADR 0005). Which
--   codes exist is decided by the domain's currency table, so the database
--   only checks the format; there is no currencies table to keep in sync.
-- * Synced tables carry version and deleted_at (ADR 0006).
-- * Rows that belong to a group reference members through (group_id, id),
--   so a share or settlement can never point to a member of another group.

CREATE TABLE users (
    id               uuid        PRIMARY KEY DEFAULT uuidv7(),
    issuer           text        NOT NULL CHECK (length(issuer) BETWEEN 1 AND 2048),
    subject          text        NOT NULL CHECK (length(subject) BETWEEN 1 AND 255),
    email            text        CHECK (length(email) <= 254),
    display_name     text        NOT NULL CHECK (length(display_name) BETWEEN 1 AND 100),
    locale           text        NOT NULL DEFAULT 'en' CHECK (locale ~ '^[a-z]{2}(-[A-Z]{2})?$'),
    default_currency text        NOT NULL DEFAULT 'EUR' CHECK (default_currency ~ '^[A-Z]{3}$'),
    created_at       timestamptz NOT NULL DEFAULT now(),
    updated_at       timestamptz NOT NULL DEFAULT now(),
    UNIQUE (issuer, subject)
);

CREATE TABLE groups (
    id            uuid        PRIMARY KEY DEFAULT uuidv7(),
    name          text        NOT NULL CHECK (length(name) BETWEEN 1 AND 100),
    base_currency text        NOT NULL CHECK (base_currency ~ '^[A-Z]{3}$'),
    version       bigint      NOT NULL DEFAULT 1 CHECK (version > 0),
    deleted_at    timestamptz,
    created_at    timestamptz NOT NULL DEFAULT now(),
    updated_at    timestamptz NOT NULL DEFAULT now(),
    created_by    uuid        REFERENCES users (id) ON DELETE SET NULL,
    updated_by    uuid        REFERENCES users (id) ON DELETE SET NULL
);

-- A member is a linked user or a placeholder with a name (e.g. a friend
-- without an account). Deleting a user requires turning their memberships
-- into placeholders first, hence no ON DELETE action on user_id. A user who
-- leaves and rejoins gets their old row back (deleted_at cleared), so their
-- earlier expenses and balance stay attached to one member.
CREATE TABLE group_members (
    id           uuid        PRIMARY KEY DEFAULT uuidv7(),
    group_id     uuid        NOT NULL REFERENCES groups (id),
    user_id      uuid        REFERENCES users (id),
    display_name text        CHECK (length(display_name) BETWEEN 1 AND 100),
    role         text        NOT NULL DEFAULT 'member' CHECK (role IN ('owner', 'member')),
    version      bigint      NOT NULL DEFAULT 1 CHECK (version > 0),
    deleted_at   timestamptz,
    created_at   timestamptz NOT NULL DEFAULT now(),
    updated_at   timestamptz NOT NULL DEFAULT now(),
    created_by   uuid        REFERENCES users (id) ON DELETE SET NULL,
    updated_by   uuid        REFERENCES users (id) ON DELETE SET NULL,
    CHECK (user_id IS NOT NULL OR display_name IS NOT NULL),
    UNIQUE (group_id, user_id),
    UNIQUE (group_id, id)
);
CREATE INDEX group_members_user_id_idx ON group_members (user_id);

-- Only the SHA-256 hash of an invite token is stored.
CREATE TABLE invites (
    id         uuid        PRIMARY KEY DEFAULT uuidv7(),
    group_id   uuid        NOT NULL REFERENCES groups (id),
    token_hash bytea       NOT NULL UNIQUE CHECK (length(token_hash) = 32),
    expires_at timestamptz NOT NULL,
    max_uses   integer     CHECK (max_uses > 0),
    uses       integer     NOT NULL DEFAULT 0 CHECK (uses >= 0 AND uses <= coalesce(max_uses, uses)),
    revoked_at timestamptz,
    created_at timestamptz NOT NULL DEFAULT now(),
    updated_at timestamptz NOT NULL DEFAULT now(),
    created_by uuid        REFERENCES users (id) ON DELETE SET NULL
);
CREATE INDEX invites_group_id_idx ON invites (group_id);

-- Built-in categories have no group and a stable key that clients
-- translate; groups add their own with a name. Built-ins use fixed IDs so
-- that every server and every offline client agrees on them.
CREATE TABLE categories (
    id         uuid        PRIMARY KEY DEFAULT uuidv7(),
    group_id   uuid        REFERENCES groups (id),
    key        text        UNIQUE CHECK (key ~ '^[a-z_]{1,50}$'),
    name       text        CHECK (length(name) BETWEEN 1 AND 50),
    version    bigint      NOT NULL DEFAULT 1 CHECK (version > 0),
    deleted_at timestamptz,
    created_at timestamptz NOT NULL DEFAULT now(),
    updated_at timestamptz NOT NULL DEFAULT now(),
    created_by uuid        REFERENCES users (id) ON DELETE SET NULL,
    updated_by uuid        REFERENCES users (id) ON DELETE SET NULL,
    CHECK ((group_id IS NULL AND key IS NOT NULL AND name IS NULL)
        OR (group_id IS NOT NULL AND key IS NULL AND name IS NOT NULL))
);
CREATE INDEX categories_group_id_idx ON categories (group_id);

INSERT INTO categories (id, key) VALUES
    ('00000000-0000-7000-8000-000000000001', 'groceries'),
    ('00000000-0000-7000-8000-000000000002', 'restaurants'),
    ('00000000-0000-7000-8000-000000000003', 'transport'),
    ('00000000-0000-7000-8000-000000000004', 'accommodation'),
    ('00000000-0000-7000-8000-000000000005', 'activities'),
    ('00000000-0000-7000-8000-000000000006', 'shopping'),
    ('00000000-0000-7000-8000-000000000007', 'household'),
    ('00000000-0000-7000-8000-000000000008', 'rent'),
    ('00000000-0000-7000-8000-000000000009', 'utilities'),
    ('00000000-0000-7000-8000-00000000000a', 'health'),
    ('00000000-0000-7000-8000-00000000000b', 'gifts'),
    ('00000000-0000-7000-8000-00000000000c', 'other');

-- One payer per expense (ADR 0008). An expense in a foreign currency keeps
-- the rate used and its source; base_amount is the converted total. Rates
-- are plain numeric with a CHECK instead of numeric(20, 10), because the
-- latter would silently round a rate with more than 10 decimals (ADR 0005).
CREATE TABLE expenses (
    id            uuid          PRIMARY KEY DEFAULT uuidv7(),
    group_id      uuid          NOT NULL REFERENCES groups (id),
    title         text          NOT NULL CHECK (length(title) BETWEEN 1 AND 200),
    category_id   uuid          REFERENCES categories (id),
    spent_on      date          NOT NULL,
    amount        bigint        NOT NULL CHECK (amount > 0),
    currency      text          NOT NULL CHECK (currency ~ '^[A-Z]{3}$'),
    exchange_rate numeric       CHECK (exchange_rate > 0 AND exchange_rate < 1e10
                                       AND scale(exchange_rate) <= 10),
    rate_source   text          CHECK (rate_source IN ('ecb', 'manual')),
    base_amount   bigint        NOT NULL CHECK (base_amount >= 0),
    payer_id      uuid          NOT NULL,
    split_method  text          NOT NULL CHECK (split_method IN ('equal', 'shares', 'percent', 'exact')),
    note          text          CHECK (length(note) <= 2000),
    version       bigint        NOT NULL DEFAULT 1 CHECK (version > 0),
    deleted_at    timestamptz,
    created_at    timestamptz   NOT NULL DEFAULT now(),
    updated_at    timestamptz   NOT NULL DEFAULT now(),
    created_by    uuid          REFERENCES users (id) ON DELETE SET NULL,
    updated_by    uuid          REFERENCES users (id) ON DELETE SET NULL,
    FOREIGN KEY (group_id, payer_id) REFERENCES group_members (group_id, id),
    UNIQUE (group_id, id),
    CHECK ((exchange_rate IS NULL) = (rate_source IS NULL)),
    CHECK (exchange_rate IS NOT NULL OR base_amount = amount)
);
CREATE INDEX expenses_group_id_spent_on_idx ON expenses (group_id, spent_on);

-- An expense may only use a built-in category or one of its own group.
-- A foreign key cannot express this because built-ins have no group.
CREATE FUNCTION check_expense_category() RETURNS trigger
LANGUAGE plpgsql AS $$
BEGIN
    IF NEW.category_id IS NOT NULL AND NOT EXISTS (
        SELECT 1 FROM categories
        WHERE id = NEW.category_id AND (group_id IS NULL OR group_id = NEW.group_id)
    ) THEN
        RAISE EXCEPTION 'category % is not available in group %', NEW.category_id, NEW.group_id
            USING ERRCODE = 'foreign_key_violation';
    END IF;
    RETURN NEW;
END
$$;

CREATE TRIGGER expenses_category_in_group
    BEFORE INSERT OR UPDATE OF category_id, group_id ON expenses
    FOR EACH ROW EXECUTE FUNCTION check_expense_category();

-- Shares are part of their expense: they are replaced as a whole whenever
-- the expense changes, so they carry no version of their own. input_value
-- is the weight, the basis points or the fixed amount, depending on the
-- split method (NULL for an equal split).
CREATE TABLE expense_shares (
    group_id    uuid   NOT NULL,
    expense_id  uuid   NOT NULL,
    member_id   uuid   NOT NULL,
    input_value bigint CHECK (input_value > 0),
    amount      bigint NOT NULL CHECK (amount >= 0),
    base_amount bigint NOT NULL CHECK (base_amount >= 0),
    PRIMARY KEY (expense_id, member_id),
    FOREIGN KEY (group_id, expense_id) REFERENCES expenses (group_id, id) ON DELETE CASCADE,
    FOREIGN KEY (group_id, member_id) REFERENCES group_members (group_id, id)
);
CREATE INDEX expense_shares_group_id_member_id_idx ON expense_shares (group_id, member_id);

CREATE TABLE settlements (
    id             uuid          PRIMARY KEY DEFAULT uuidv7(),
    group_id       uuid          NOT NULL REFERENCES groups (id),
    from_member_id uuid          NOT NULL,
    to_member_id   uuid          NOT NULL,
    amount         bigint        NOT NULL CHECK (amount > 0),
    currency       text          NOT NULL CHECK (currency ~ '^[A-Z]{3}$'),
    exchange_rate  numeric       CHECK (exchange_rate > 0 AND exchange_rate < 1e10
                                        AND scale(exchange_rate) <= 10),
    rate_source    text          CHECK (rate_source IN ('ecb', 'manual')),
    base_amount    bigint        NOT NULL CHECK (base_amount >= 0),
    settled_on     date          NOT NULL,
    note           text          CHECK (length(note) <= 2000),
    version        bigint        NOT NULL DEFAULT 1 CHECK (version > 0),
    deleted_at     timestamptz,
    created_at     timestamptz   NOT NULL DEFAULT now(),
    updated_at     timestamptz   NOT NULL DEFAULT now(),
    created_by     uuid          REFERENCES users (id) ON DELETE SET NULL,
    updated_by     uuid          REFERENCES users (id) ON DELETE SET NULL,
    FOREIGN KEY (group_id, from_member_id) REFERENCES group_members (group_id, id),
    FOREIGN KEY (group_id, to_member_id) REFERENCES group_members (group_id, id),
    CHECK (from_member_id <> to_member_id),
    CHECK ((exchange_rate IS NULL) = (rate_source IS NULL)),
    CHECK (exchange_rate IS NOT NULL OR base_amount = amount)
);
CREATE INDEX settlements_group_id_idx ON settlements (group_id);
