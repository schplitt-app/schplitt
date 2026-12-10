-- Receipts (ADR 0006): a user may add only so many receipts within an
-- hour (RECEIPT_UPLOADS_PER_HOUR). The check reads the user's latest
-- receipts, deleted ones included, so they get an index by uploader and
-- time.

CREATE INDEX receipts_created_by_created_at_idx ON receipts (created_by, created_at);
