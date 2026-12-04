-- Invites (ADR 0013): links that let people join a group. The table exists
-- since the initial schema; this adds what the use cases need.
--
-- * placeholder_id: a personal invite for a placeholder. Whoever accepts it
--   becomes that member and keeps its expenses and balance. Such an invite
--   can be used once.
-- * revoked_by: who revoked the invite, next to revoked_at.
-- * Invites last at most 30 days (720 hours) and can be used at most 1000
--   times. The use cases enforce the same limits with clear errors.

ALTER TABLE invites
    ADD COLUMN placeholder_id uuid,
    ADD COLUMN revoked_by     uuid REFERENCES users (id) ON DELETE SET NULL,
    ADD CONSTRAINT invites_placeholder_fkey
        FOREIGN KEY (group_id, placeholder_id) REFERENCES group_members (group_id, id),
    ADD CONSTRAINT invites_placeholder_single_use
        CHECK (placeholder_id IS NULL OR max_uses IS NOT DISTINCT FROM 1),
    ADD CONSTRAINT invites_lifetime
        CHECK (expires_at > created_at AND expires_at <= created_at + interval '720 hours'),
    ADD CONSTRAINT invites_max_uses_limit CHECK (max_uses <= 1000);
