-- Devices that receive push notifications, and groups members muted
-- (ADR 0021).
--
-- * A device is an app installation; the app chooses its ID. It reaches
--   the device through FCM, APNs (production or sandbox, for development
--   builds) or UnifiedPush. `token` is the FCM or APNs token or the
--   UnifiedPush endpoint; UnifiedPush messages are encrypted with Web Push
--   (RFC 8291), so those devices also keep their public key and auth
--   secret. A token belongs to one device: an app that signs in with
--   another account moves it. Tokens have at most 2048 characters, so
--   they always fit the unique index.
-- * Each device chooses the kinds of events it is notified about; all are
--   on at first. Devices belong to users, not groups, and go with them.
-- * last_seen_at is when the app last registered the device. A user keeps
--   the devices seen most recently, which the index finds.
-- * muted_groups lists the members who do not want notifications from
--   their group, on any device. Members are removed by marking them
--   deleted, so a trigger unmutes them then; a member who rejoins starts
--   unmuted.

CREATE TABLE devices (
    id               uuid        PRIMARY KEY,
    user_id          uuid        NOT NULL REFERENCES users (id) ON DELETE CASCADE,
    transport        text        NOT NULL
                                 CHECK (transport IN ('fcm', 'apns', 'apns_sandbox', 'unifiedpush')),
    token            text        NOT NULL UNIQUE CHECK (length(token) BETWEEN 1 AND 2048),
    web_push_p256dh  bytea       CHECK (length(web_push_p256dh) = 65),
    web_push_auth    bytea       CHECK (length(web_push_auth) = 16),
    new_expenses     boolean     NOT NULL DEFAULT true,
    changed_expenses boolean     NOT NULL DEFAULT true,
    payments         boolean     NOT NULL DEFAULT true,
    last_seen_at     timestamptz NOT NULL DEFAULT now(),
    created_at       timestamptz NOT NULL DEFAULT now(),
    updated_at       timestamptz NOT NULL DEFAULT now(),
    CHECK ((transport = 'unifiedpush') = (web_push_p256dh IS NOT NULL)),
    CHECK ((transport = 'unifiedpush') = (web_push_auth IS NOT NULL))
);
CREATE INDEX devices_user_id_last_seen_at_idx ON devices (user_id, last_seen_at);

CREATE TABLE muted_groups (
    group_id   uuid        NOT NULL,
    member_id  uuid        NOT NULL,
    created_at timestamptz NOT NULL DEFAULT now(),
    updated_at timestamptz NOT NULL DEFAULT now(),
    PRIMARY KEY (group_id, member_id),
    FOREIGN KEY (group_id, member_id) REFERENCES group_members (group_id, id) ON DELETE CASCADE
);

CREATE FUNCTION unmute_removed_member() RETURNS trigger
LANGUAGE plpgsql AS $$
BEGIN
    DELETE FROM muted_groups WHERE group_id = NEW.group_id AND member_id = NEW.id;
    RETURN NULL;
END
$$;

CREATE TRIGGER group_members_unmute_removed
    AFTER UPDATE OF deleted_at ON group_members
    FOR EACH ROW WHEN (NEW.deleted_at IS NOT NULL AND OLD.deleted_at IS NULL)
    EXECUTE FUNCTION unmute_removed_member();
