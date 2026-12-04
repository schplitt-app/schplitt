-- Group permissions (ADR 0012): owners decide what the other members may
-- do. The defaults trust every member with everything, as most groups are
-- friends; owners can always do all of it.
--
-- * members_can_invite: create invite links.
-- * members_can_manage_members: add, rename and remove placeholders, and
--   remove members who are not owners.
-- * members_can_edit_all_entries: change and delete every expense and
--   payment; otherwise only those they created or paid.

ALTER TABLE groups
    ADD COLUMN members_can_invite           boolean NOT NULL DEFAULT true,
    ADD COLUMN members_can_manage_members   boolean NOT NULL DEFAULT true,
    ADD COLUMN members_can_edit_all_entries boolean NOT NULL DEFAULT true;

-- Only people with an account can own a group.
ALTER TABLE group_members
    ADD CONSTRAINT group_members_owner_is_user CHECK (role = 'member' OR user_id IS NOT NULL);

-- Every group that is not deleted keeps at least one active owner, so
-- someone can still change its settings. The use cases refuse such changes
-- with a clear error; this trigger also catches two owners stepping down at
-- the same time. Locking the group row makes owner changes of one group
-- wait for each other, and the check after the lock sees the other's
-- committed change (each statement in a function takes a new snapshot).
CREATE FUNCTION check_group_keeps_an_owner() RETURNS trigger
LANGUAGE plpgsql AS $$
BEGIN
    PERFORM 1 FROM groups WHERE id = OLD.group_id FOR UPDATE;
    IF NOT EXISTS (
        SELECT 1 FROM group_members
        WHERE group_id = OLD.group_id AND role = 'owner' AND deleted_at IS NULL
    ) AND EXISTS (
        SELECT 1 FROM groups WHERE id = OLD.group_id AND deleted_at IS NULL
    ) THEN
        RAISE EXCEPTION 'group % would have no owner', OLD.group_id
            USING ERRCODE = 'check_violation', CONSTRAINT = 'group_members_owner_required';
    END IF;
    RETURN NULL;
END
$$;

CREATE TRIGGER group_members_keep_an_owner
    AFTER UPDATE OF role, deleted_at OR DELETE ON group_members
    FOR EACH ROW
    WHEN (OLD.role = 'owner' AND OLD.deleted_at IS NULL)
    EXECUTE FUNCTION check_group_keeps_an_owner();
