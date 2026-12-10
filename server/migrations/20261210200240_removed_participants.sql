-- Push notifications (ADR 0008): members taken off an expense hear that
-- it changed, like those still on it.
--
-- * The notification job sees an expense as it is now, so it cannot tell
--   who was on it before. Saving an expense replaces its payers and
--   shares; a trigger notes every member whose row is deleted, by the
--   transaction that deleted it. The job adds them to the participants of
--   the expense's change in the same transaction and deletes the rows it
--   has read, so the table stays small.
-- * Members still on the expense are noted too, as their rows are
--   replaced; they are participants anyway, and the job takes each user
--   once.
-- * No foreign keys: the rows are short-lived notes, only compared.
--   Payers and shares are deleted only when an expense is saved.

CREATE TABLE removed_participants (
    group_id   uuid        NOT NULL,
    tx         xid8        NOT NULL DEFAULT pg_current_xact_id(),
    expense_id uuid        NOT NULL,
    member_id  uuid        NOT NULL,
    created_at timestamptz NOT NULL DEFAULT now(),
    updated_at timestamptz NOT NULL DEFAULT now(),
    PRIMARY KEY (tx, expense_id, member_id)
);

CREATE FUNCTION note_removed_participant() RETURNS trigger
LANGUAGE plpgsql AS $$
BEGIN
    INSERT INTO removed_participants (group_id, expense_id, member_id)
    VALUES (OLD.group_id, OLD.expense_id, OLD.member_id)
    ON CONFLICT DO NOTHING;
    RETURN NULL;
END
$$;

CREATE TRIGGER expense_payers_note_removed
    AFTER DELETE ON expense_payers
    FOR EACH ROW EXECUTE FUNCTION note_removed_participant();

CREATE TRIGGER expense_shares_note_removed
    AFTER DELETE ON expense_shares
    FOR EACH ROW EXECUTE FUNCTION note_removed_participant();
