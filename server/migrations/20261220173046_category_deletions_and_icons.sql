-- Groups delete built-in categories they do not use, and bring them back;
-- their own categories get an icon (ADR 0005).
--
-- * icon is a key such as 'fuel' that clients map to their icon sets
--   (api/category-icons.json); NULL shows the tag. The database checks
--   only its form, so newer clients can add icons. Built-in categories
--   have their icon by their key. The activity log leaves icons out: its
--   snapshot keeps only the name.
--
-- * built_in_category_deletions says which group deleted which built-in
--   category. The category itself belongs to every group and never
--   changes. Restoring sets deleted_at back to NULL and keeps the row, so
--   the activity log knows who did it. There is no version: a category is
--   there or not, so two changes cannot conflict.
-- * Expenses may not use a category their group deleted. Deleting takes
--   the group's row (FOR NO KEY UPDATE) before it clears the expenses, and
--   the check takes it FOR SHARE, as saving an expense does anyway: an
--   expense saved meanwhile either waits and is refused, or makes the
--   deletion wait and is cleared with the others.
-- * The expenses lose the category as a side effect. As for a group's own
--   categories, nobody is notified about that and the activity log hides
--   it: both triggers now ask category_deleted().
-- * The activity log shows the deletion, and the restoring as "created",
--   an event older apps know. The snapshot has the category's key instead
--   of a name; clients translate it.

ALTER TABLE categories
    ADD COLUMN icon text CHECK (icon ~ '^[a-z][a-z0-9_]{0,29}$'),
    ADD CONSTRAINT categories_icon_only_for_own CHECK (icon IS NULL OR key IS NULL);

CREATE TABLE built_in_category_deletions (
    group_id    uuid        NOT NULL REFERENCES groups (id),
    category_id uuid        NOT NULL REFERENCES categories (id),
    deleted_at  timestamptz,
    created_at  timestamptz NOT NULL DEFAULT now(),
    updated_at  timestamptz NOT NULL DEFAULT now(),
    updated_by  uuid        REFERENCES users (id) ON DELETE SET NULL,
    PRIMARY KEY (group_id, category_id)
);

-- Whether the group deleted the category, its own or a built-in one.
CREATE FUNCTION category_deleted(in_group uuid, category uuid) RETURNS boolean
LANGUAGE sql STABLE AS $$
    SELECT EXISTS (
        SELECT 1 FROM categories c WHERE c.id = category AND c.deleted_at IS NOT NULL
    ) OR EXISTS (
        SELECT 1 FROM built_in_category_deletions d
        WHERE d.group_id = in_group AND d.category_id = category AND d.deleted_at IS NOT NULL
    )
$$;

CREATE OR REPLACE FUNCTION check_expense_category() RETURNS trigger
LANGUAGE plpgsql AS $$
BEGIN
    -- An expense that keeps its category needs no check: deleting the
    -- category clears it anyway. Locking here would deadlock with that
    -- deletion, which locks the category before the expenses, while
    -- this update already holds the expense.
    IF NEW.category_id IS NULL
        OR (TG_OP = 'UPDATE' AND NEW.category_id = OLD.category_id
            AND NEW.group_id = OLD.group_id)
    THEN
        RETURN NEW;
    END IF;
    IF EXISTS (SELECT 1 FROM categories WHERE id = NEW.category_id AND group_id IS NULL) THEN
        PERFORM 1 FROM groups WHERE id = NEW.group_id FOR SHARE;
        -- Its own statement, so it sees a deletion the lock waited for.
        IF NOT category_deleted(NEW.group_id, NEW.category_id) THEN
            RETURN NEW;
        END IF;
    ELSE
        PERFORM 1 FROM categories
        WHERE id = NEW.category_id AND group_id = NEW.group_id AND deleted_at IS NULL
        FOR SHARE;
        IF FOUND THEN
            RETURN NEW;
        END IF;
    END IF;
    RAISE EXCEPTION 'category % is not available in group %', NEW.category_id, NEW.group_id
        USING ERRCODE = 'foreign_key_violation';
END
$$;

-- Built-in categories have no name.
CREATE OR REPLACE FUNCTION category_snapshot(category_id uuid) RETURNS jsonb
LANGUAGE sql STABLE AS $$
    SELECT CASE WHEN c.key IS NULL THEN jsonb_build_object('name', c.name)
                ELSE jsonb_build_object('key', c.key) END
    FROM categories c WHERE c.id = category_snapshot.category_id
$$;

CREATE FUNCTION record_built_in_category_activity() RETURNS trigger
LANGUAGE plpgsql AS $$
BEGIN
    INSERT INTO activities (group_id, entity, entity_id, event, actor, snapshot)
    VALUES (
        NEW.group_id, 'category', NEW.category_id,
        CASE WHEN NEW.deleted_at IS NULL THEN 'created' ELSE 'deleted' END,
        (SELECT m.id FROM group_members m
         WHERE m.group_id = NEW.group_id AND m.user_id = NEW.updated_by),
        category_snapshot(NEW.category_id))
    ON CONFLICT (tx, entity, entity_id) DO NOTHING;
    RETURN NULL;
END
$$;

-- Only deleted_at counts: taking a deleted user off the row is no news.
CREATE CONSTRAINT TRIGGER built_in_category_deletions_record_activity
    AFTER INSERT OR UPDATE OF deleted_at ON built_in_category_deletions
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION record_built_in_category_activity();

-- As in the migration account_deletion, but for category_deleted().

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
        -- A deleted user taken off the row.
        IF (to_jsonb(NEW) - 'created_by' - 'updated_by')
            = (to_jsonb(OLD) - 'created_by' - 'updated_by') THEN
            RETURN NULL;
        END IF;
        actor := NEW.updated_by;
        IF OLD.deleted_at IS NULL AND NEW.deleted_at IS NOT NULL THEN
            event := 'deleted';
        ELSIF NEW.deleted_at IS NULL THEN
            event := 'changed';
        END IF;
    END IF;
    -- Nested, because settlements and receipts have no category_id.
    IF TG_TABLE_NAME = 'expenses' AND event = 'changed' THEN
        IF OLD.category_id IS NOT NULL AND NEW.category_id IS NULL AND category_deleted(OLD.group_id, OLD.category_id) THEN
            event := NULL;
        END IF;
    END IF;
    INSERT INTO change_log (group_id, entity, entity_id, event, actor)
    VALUES (NEW.group_id, TG_ARGV[0], NEW.id, event, actor)
    ON CONFLICT DO NOTHING;
    RETURN NULL;
END
$$;

CREATE OR REPLACE FUNCTION record_activity() RETURNS trigger
LANGUAGE plpgsql AS $$
DECLARE
    v_entity   text := TG_ARGV[0];
    v_group    uuid;
    v_acting   uuid;
    v_actor    uuid;
    v_event    text;
    v_snapshot jsonb;
BEGIN
    IF v_entity = 'group' THEN
        v_group := NEW.id;
    ELSE
        v_group := NEW.group_id;
    END IF;
    -- Built-in categories.
    IF v_group IS NULL THEN
        RETURN NULL;
    END IF;

    IF TG_OP = 'INSERT' THEN
        v_acting := NEW.created_by;
        v_event := 'created';
        IF v_entity = 'member' THEN
            v_event := CASE WHEN NEW.user_id IS NULL THEN 'added' ELSE 'joined' END;
            -- The creator joining the group they create is part of that.
            IF EXISTS (
                SELECT 1 FROM activities a
                WHERE a.tx = pg_current_xact_id() AND a.entity = 'group'
                  AND a.entity_id = v_group AND a.event = 'created'
            ) THEN
                v_event := NULL;
            END IF;
        END IF;
    ELSE
        -- A deleted user taken off the row.
        IF (to_jsonb(NEW) - 'created_by' - 'updated_by')
            = (to_jsonb(OLD) - 'created_by' - 'updated_by') THEN
            RETURN NULL;
        END IF;
        v_acting := NEW.updated_by;
        IF OLD.deleted_at IS NOT NULL AND NEW.deleted_at IS NOT NULL THEN
            RETURN NULL;
        ELSIF OLD.deleted_at IS NULL AND NEW.deleted_at IS NOT NULL THEN
            v_event := 'deleted';
            IF v_entity = 'member' THEN
                v_event := CASE WHEN NEW.user_id = NEW.updated_by THEN 'left' ELSE 'removed' END;
            END IF;
        ELSE
            v_event := 'changed';
            -- Nested, because only members have user_id; back after
            -- leaving, taking over a placeholder, or becoming one when
            -- the account is deleted.
            IF v_entity = 'member' THEN
                IF OLD.deleted_at IS NOT NULL OR (OLD.user_id IS NULL AND NEW.user_id IS NOT NULL) THEN
                    v_event := 'joined';
                ELSIF OLD.user_id IS NOT NULL AND NEW.user_id IS NULL THEN
                    v_event := 'account_deleted';
                    v_actor := NEW.id;
                END IF;
            END IF;
        END IF;
        -- Nested, because only expenses have category_id.
        IF v_entity = 'expense' AND v_event = 'changed' THEN
            IF OLD.category_id IS NOT NULL AND NEW.category_id IS NULL AND category_deleted(OLD.group_id, OLD.category_id) THEN
                v_event := NULL;
            END IF;
        END IF;
    END IF;

    v_snapshot := CASE v_entity
        WHEN 'group' THEN group_snapshot(NEW.id)
        WHEN 'member' THEN member_snapshot(NEW.id)
        WHEN 'category' THEN category_snapshot(NEW.id)
        WHEN 'expense' THEN expense_snapshot(NEW.id)
        WHEN 'payment' THEN payment_snapshot(NEW.id)
    END;

    -- A save that changes nothing the log keeps, such as the same values
    -- sent again, is not news. Deleting, leaving and joining are, though
    -- the snapshot stays the same.
    IF (v_event = 'changed' OR v_event IS NULL) AND TG_OP = 'UPDATE' AND v_snapshot = (
        SELECT a.snapshot FROM activities a
        WHERE a.entity = v_entity AND a.entity_id = NEW.id
        ORDER BY a.id DESC LIMIT 1
    ) THEN
        RETURN NULL;
    END IF;

    INSERT INTO activities (group_id, entity, entity_id, event, actor, snapshot)
    VALUES (
        v_group, v_entity, NEW.id, v_event,
        coalesce(v_actor, (
            SELECT m.id FROM group_members m
            WHERE m.group_id = v_group AND m.user_id = v_acting)),
        v_snapshot)
    ON CONFLICT (tx, entity, entity_id) DO NOTHING;
    RETURN NULL;
END
$$;
