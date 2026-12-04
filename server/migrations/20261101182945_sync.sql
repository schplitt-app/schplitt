-- Offline sync (ADR 0006, ADR 0018): clients pull what changed in a group
-- and push the changes they made offline.
--
-- * change_log names the expenses and payments that changed, by the
--   transaction that changed them. Triggers write it, so every change is
--   logged in its own transaction, side effects included: deleting a
--   category changes its expenses. Groups, members and categories are
--   small and sent in full with every pull, so they need no log.
-- * A pull reads the log up to the oldest transaction still running,
--   pg_snapshot_xmin(pg_current_snapshot()). Every transaction before it
--   has ended, so a later pull that starts there misses nothing. A
--   sequence could not promise this: numbers are taken in one order and
--   committed in another.
-- * A transaction that changes a row several times logs it once.
-- * Rows of change_log and processed_mutations never change, so they only
--   have created_at.
-- * processed_mutations records the mutations a push applied, so a client
--   that sends one again (say, after losing the response) does not apply
--   it twice. Mutation IDs come from clients and are scoped to their user.

CREATE TABLE change_log (
    group_id   uuid        NOT NULL REFERENCES groups (id),
    tx         xid8        NOT NULL DEFAULT pg_current_xact_id(),
    entity     text        NOT NULL CHECK (entity IN ('expense', 'payment')),
    entity_id  uuid        NOT NULL,
    created_at timestamptz NOT NULL DEFAULT now(),
    PRIMARY KEY (group_id, tx, entity, entity_id)
);

CREATE FUNCTION log_change() RETURNS trigger
LANGUAGE plpgsql AS $$
BEGIN
    INSERT INTO change_log (group_id, entity, entity_id)
    VALUES (NEW.group_id, TG_ARGV[0], NEW.id)
    ON CONFLICT DO NOTHING;
    RETURN NULL;
END
$$;

CREATE TRIGGER expenses_log_change
    AFTER INSERT OR UPDATE ON expenses
    FOR EACH ROW EXECUTE FUNCTION log_change('expense');

CREATE TRIGGER settlements_log_change
    AFTER INSERT OR UPDATE ON settlements
    FOR EACH ROW EXECUTE FUNCTION log_change('payment');

CREATE TABLE processed_mutations (
    user_id     uuid        NOT NULL REFERENCES users (id) ON DELETE CASCADE,
    mutation_id uuid        NOT NULL,
    created_at  timestamptz NOT NULL DEFAULT now(),
    PRIMARY KEY (user_id, mutation_id)
);
