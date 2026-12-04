-- Receipts (ADR 0019): photos or PDFs attached to an expense. The files
-- live in an S3 bucket; this table keeps what the server knows of them.
--
-- * Clients choose the ID (UUIDv7), so an upload sent again names the same
--   receipt. storage_key names the object; it contains the content's hash,
--   so an upload never overwrites another receipt's file.
-- * media_type is what the server found in the file's first bytes, not
--   what a client claimed. size allows up to 100 MiB; the server's
--   setting (10 MiB by default) is the real limit.
-- * A deleted receipt, or one of a deleted expense or group, keeps its row
--   for sync; a cleanup job removes its file and sets purged_at.
-- * Receipts sync like expenses and payments: change_log also names them.

CREATE TABLE receipts (
    id          uuid        PRIMARY KEY DEFAULT uuidv7(),
    group_id    uuid        NOT NULL,
    expense_id  uuid        NOT NULL,
    media_type  text        NOT NULL CHECK (media_type IN ('image/jpeg', 'image/png',
                                                           'image/heic', 'application/pdf')),
    size        bigint      NOT NULL CHECK (size > 0 AND size <= 104857600),
    sha256      bytea       NOT NULL CHECK (length(sha256) = 32),
    storage_key text        NOT NULL UNIQUE CHECK (length(storage_key) BETWEEN 1 AND 200),
    version     bigint      NOT NULL DEFAULT 1 CHECK (version > 0),
    deleted_at  timestamptz,
    purged_at   timestamptz,
    created_at  timestamptz NOT NULL DEFAULT now(),
    updated_at  timestamptz NOT NULL DEFAULT now(),
    created_by  uuid        REFERENCES users (id) ON DELETE SET NULL,
    updated_by  uuid        REFERENCES users (id) ON DELETE SET NULL,
    FOREIGN KEY (group_id, expense_id) REFERENCES expenses (group_id, id)
);
CREATE INDEX receipts_group_id_expense_id_idx ON receipts (group_id, expense_id);
-- The cleanup job looks for files still to remove.
CREATE INDEX receipts_unpurged_idx ON receipts (id) WHERE purged_at IS NULL;

-- Removing the file (purged_at) changes nothing clients see.
CREATE TRIGGER receipts_log_insert
    AFTER INSERT ON receipts
    FOR EACH ROW EXECUTE FUNCTION log_change('receipt');

CREATE TRIGGER receipts_log_update
    AFTER UPDATE ON receipts
    FOR EACH ROW
    WHEN (OLD.purged_at IS NOT DISTINCT FROM NEW.purged_at)
    EXECUTE FUNCTION log_change('receipt');

ALTER TABLE change_log
    DROP CONSTRAINT change_log_entity_check,
    ADD CONSTRAINT change_log_entity_check
        CHECK (entity IN ('expense', 'payment', 'receipt'));
