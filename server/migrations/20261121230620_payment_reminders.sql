-- Notifications about joins and payment reminders (ADR 0043).
--
-- * payment_reminders records who asked whom to pay in which group. The
--   notification job reads new rows by transaction, like change_log, and
--   the server allows one reminder per sender and member a day; the index
--   on the sender finds their recent ones. Rows stay: one per day and pair
--   keeps the table small.
-- * Joins are read from activities (ADR 0041), which records them with
--   their transaction; a partial index finds them.
-- * Devices get two more settings, on at first like the others.

CREATE TABLE payment_reminders (
    id         uuid        PRIMARY KEY DEFAULT uuidv7(),
    group_id   uuid        NOT NULL REFERENCES groups (id),
    sender_id  uuid        NOT NULL,
    member_id  uuid        NOT NULL,
    tx         xid8        NOT NULL DEFAULT pg_current_xact_id(),
    created_at timestamptz NOT NULL DEFAULT now(),
    updated_at timestamptz NOT NULL DEFAULT now(),
    CHECK (sender_id <> member_id),
    FOREIGN KEY (group_id, sender_id) REFERENCES group_members (group_id, id),
    FOREIGN KEY (group_id, member_id) REFERENCES group_members (group_id, id)
);
CREATE INDEX payment_reminders_group_id_sender_id_created_at_idx
    ON payment_reminders (group_id, sender_id, created_at);
CREATE INDEX payment_reminders_tx_idx ON payment_reminders (tx);

CREATE INDEX activities_joined_tx_idx ON activities (tx) WHERE event = 'joined';

ALTER TABLE devices
    ADD COLUMN new_members       boolean NOT NULL DEFAULT true,
    ADD COLUMN payment_reminders boolean NOT NULL DEFAULT true;
