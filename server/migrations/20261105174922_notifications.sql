-- Push notifications (ADR 0022): a job reads change_log and tells the
-- members an expense or payment names that someone changed it.
--
-- * change_log now says what happened to the row (event) and who did it
--   (actor), as the trigger saw it. The row may change again before the
--   job reads it, and only the trigger knows why it changed. Deleting a
--   category takes it off its expenses as a side effect; those changes
--   have no event, so nobody is notified about them. Rows logged before
--   this migration have neither.
-- * actor has no foreign key: the log only compares it, and a deleted
--   user's ID simply matches nobody.
-- * The job reads the log of all groups from its cursor on, so the log
--   gets an index on tx. notification_cursor has one row; it starts at
--   the transactions running now, so the job does not notify about the
--   past.
-- * vapid_key holds the server's key for Web Push (RFC 8292), a PKCS#8
--   document. The server creates it when it first starts. UnifiedPush
--   distributors may tie a device to it, so it must never change; it is
--   part of every database backup. It is a secret the server signs with,
--   so it cannot be stored as a hash.
-- * Devices not seen for a long time are deleted; the index finds them.

ALTER TABLE change_log
    ADD COLUMN event text CHECK (event IN ('created', 'changed', 'deleted')),
    ADD COLUMN actor uuid;
CREATE INDEX change_log_tx_idx ON change_log (tx);

CREATE OR REPLACE FUNCTION log_change() RETURNS trigger
LANGUAGE plpgsql AS $$
DECLARE
    event text;
    actor uuid;
BEGIN
    IF TG_OP = 'INSERT' THEN
        event := 'created';
        actor := NEW.created_by;
    ELSE
        actor := NEW.updated_by;
        IF OLD.deleted_at IS NULL AND NEW.deleted_at IS NOT NULL THEN
            event := 'deleted';
        ELSIF NEW.deleted_at IS NULL THEN
            event := 'changed';
        END IF;
    END IF;
    -- Nested, because settlements and receipts have no category_id.
    IF TG_TABLE_NAME = 'expenses' AND event = 'changed' THEN
        IF OLD.category_id IS NOT NULL AND NEW.category_id IS NULL AND EXISTS (
            SELECT 1 FROM categories WHERE id = OLD.category_id AND deleted_at IS NOT NULL
        ) THEN
            event := NULL;
        END IF;
    END IF;
    INSERT INTO change_log (group_id, entity, entity_id, event, actor)
    VALUES (NEW.group_id, TG_ARGV[0], NEW.id, event, actor)
    ON CONFLICT DO NOTHING;
    RETURN NULL;
END
$$;

CREATE TABLE notification_cursor (
    id         boolean     PRIMARY KEY DEFAULT true CHECK (id),
    tx         xid8        NOT NULL,
    created_at timestamptz NOT NULL DEFAULT now(),
    updated_at timestamptz NOT NULL DEFAULT now()
);
INSERT INTO notification_cursor (tx) VALUES (pg_snapshot_xmin(pg_current_snapshot()));

CREATE TABLE vapid_key (
    id          boolean     PRIMARY KEY DEFAULT true CHECK (id),
    private_key bytea       NOT NULL CHECK (length(private_key) BETWEEN 1 AND 1024),
    created_at  timestamptz NOT NULL DEFAULT now(),
    updated_at  timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX devices_last_seen_at_idx ON devices (last_seen_at);
