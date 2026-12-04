-- Deleting an account (ADR 0042).
--
-- * The user's memberships stay as placeholders with their name, so
--   balances and entries keep their people. The activity log shows this
--   as a new event, account_deleted, done by the member themselves: the
--   user is gone by the time the deferred trigger runs, so the actor
--   cannot be found through user_id any more.
-- * Deleting the user sets created_by and updated_by of everything they
--   wrote to NULL (ON DELETE SET NULL). Nothing a member cares about
--   changes, so such updates must not reach the change log (sync and push
--   notifications) or the activity log. Both triggers now skip updates
--   that change only these two columns. The server bumps version and
--   updated_at with every real change, so no real change looks like this.

ALTER TABLE activities
    DROP CONSTRAINT activities_event_check,
    ADD CONSTRAINT activities_event_check
        CHECK (event IN ('created', 'changed', 'deleted', 'added', 'joined', 'left', 'removed',
                         'account_deleted'));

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
            IF OLD.category_id IS NOT NULL AND NEW.category_id IS NULL AND EXISTS (
                SELECT 1 FROM categories c WHERE c.id = OLD.category_id AND c.deleted_at IS NOT NULL
            ) THEN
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
