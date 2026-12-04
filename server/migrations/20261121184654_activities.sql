-- Activity log (ADR 0041): who changed what in a group, and when.
--
-- * activities holds one row per object and transaction: the event, the
--   member who acted, and the object's state after the change as a
--   snapshot. The state before is the previous row's snapshot of the same
--   object, so readers compare the two.
-- * Deferred constraint triggers write the rows at commit. By then the
--   transaction is complete: an expense's payers and shares, written after
--   the expense row, are in its snapshot. The first change of an object in
--   a transaction decides the event; later ones only meet the unique key.
-- * A change that leaves the snapshot as it was is not logged.
-- * Rows without an event are hidden: side effects, such as a deleted
--   category taken off its expenses, and the snapshots this migration
--   takes of everything that exists. They keep the next diff right.
-- * actor is the member the user is in the group, so the log keeps naming
--   them after their account is gone. created_at is the time the
--   transaction started, like the rows it describes.
-- * Built-in categories have no group and never change; they are not
--   logged.

CREATE TABLE activities (
    id         bigint      GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    group_id   uuid        NOT NULL REFERENCES groups (id),
    tx         xid8        NOT NULL DEFAULT pg_current_xact_id(),
    entity     text        NOT NULL
                           CHECK (entity IN ('group', 'member', 'category', 'expense', 'payment')),
    entity_id  uuid        NOT NULL,
    event      text        CHECK (event IN ('created', 'changed', 'deleted',
                                            'added', 'joined', 'left', 'removed')),
    actor      uuid,
    snapshot   jsonb       NOT NULL,
    created_at timestamptz NOT NULL DEFAULT now(),
    UNIQUE (tx, entity, entity_id),
    FOREIGN KEY (group_id, actor) REFERENCES group_members (group_id, id)
);
CREATE INDEX activities_group_id_id_idx ON activities (group_id, id) WHERE event IS NOT NULL;
CREATE INDEX activities_entity_id_idx ON activities (entity, entity_id, id);

-- Snapshots use the keys the server reads (infrastructure::postgres::
-- activity_repository). Rates are text, so no decimal is lost; payers and
-- shares are ordered by member.

CREATE FUNCTION group_snapshot(group_id uuid) RETURNS jsonb
LANGUAGE sql STABLE AS $$
    SELECT jsonb_build_object(
        'name', g.name,
        'base_currency', g.base_currency,
        'members_can_invite', g.members_can_invite,
        'members_can_manage_members', g.members_can_manage_members,
        'members_can_edit_all_entries', g.members_can_edit_all_entries)
    FROM groups g WHERE g.id = group_snapshot.group_id
$$;

CREATE FUNCTION member_snapshot(member_id uuid) RETURNS jsonb
LANGUAGE sql STABLE AS $$
    SELECT jsonb_build_object(
        'name', coalesce(m.display_name, u.display_name),
        'role', m.role,
        'placeholder', m.user_id IS NULL)
    FROM group_members m LEFT JOIN users u ON u.id = m.user_id
    WHERE m.id = member_snapshot.member_id
$$;

CREATE FUNCTION category_snapshot(category_id uuid) RETURNS jsonb
LANGUAGE sql STABLE AS $$
    SELECT jsonb_build_object('name', c.name)
    FROM categories c WHERE c.id = category_snapshot.category_id
$$;

CREATE FUNCTION expense_snapshot(expense_id uuid) RETURNS jsonb
LANGUAGE sql STABLE AS $$
    SELECT jsonb_build_object(
        'title', e.title,
        'category_id', e.category_id,
        'spent_on', e.spent_on,
        'amount', e.amount,
        'currency', e.currency,
        'exchange_rate', e.exchange_rate::text,
        'base_amount', e.base_amount,
        'split_method', e.split_method,
        'note', e.note,
        'payers', coalesce((
            SELECT jsonb_agg(jsonb_build_object('member_id', p.member_id, 'amount', p.amount)
                             ORDER BY p.member_id)
            FROM expense_payers p WHERE p.expense_id = e.id), '[]'::jsonb),
        'shares', coalesce((
            SELECT jsonb_agg(jsonb_build_object('member_id', s.member_id, 'amount', s.amount,
                                                'value', s.input_value)
                             ORDER BY s.member_id)
            FROM expense_shares s WHERE s.expense_id = e.id), '[]'::jsonb))
    FROM expenses e WHERE e.id = expense_snapshot.expense_id
$$;

CREATE FUNCTION payment_snapshot(payment_id uuid) RETURNS jsonb
LANGUAGE sql STABLE AS $$
    SELECT jsonb_build_object(
        'from_member_id', s.from_member_id,
        'to_member_id', s.to_member_id,
        'amount', s.amount,
        'currency', s.currency,
        'exchange_rate', s.exchange_rate::text,
        'base_amount', s.base_amount,
        'paid_on', s.settled_on,
        'note', s.note)
    FROM settlements s WHERE s.id = payment_snapshot.payment_id
$$;

CREATE FUNCTION record_activity() RETURNS trigger
LANGUAGE plpgsql AS $$
DECLARE
    v_entity   text := TG_ARGV[0];
    v_group    uuid;
    v_acting   uuid;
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
            -- leaving, or taking over a placeholder.
            IF v_entity = 'member' THEN
                IF OLD.deleted_at IS NOT NULL OR (OLD.user_id IS NULL AND NEW.user_id IS NOT NULL) THEN
                    v_event := 'joined';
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
        (SELECT m.id FROM group_members m WHERE m.group_id = v_group AND m.user_id = v_acting),
        v_snapshot)
    ON CONFLICT (tx, entity, entity_id) DO NOTHING;
    RETURN NULL;
END
$$;

CREATE CONSTRAINT TRIGGER groups_record_activity
    AFTER INSERT OR UPDATE ON groups
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION record_activity('group');

CREATE CONSTRAINT TRIGGER group_members_record_activity
    AFTER INSERT OR UPDATE ON group_members
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION record_activity('member');

CREATE CONSTRAINT TRIGGER categories_record_activity
    AFTER INSERT OR UPDATE ON categories
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION record_activity('category');

CREATE CONSTRAINT TRIGGER expenses_record_activity
    AFTER INSERT OR UPDATE ON expenses
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION record_activity('expense');

CREATE CONSTRAINT TRIGGER settlements_record_activity
    AFTER INSERT OR UPDATE ON settlements
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION record_activity('payment');

-- What exists now, hidden, as the starting point for later diffs.
INSERT INTO activities (group_id, entity, entity_id, snapshot)
SELECT g.id, 'group', g.id, group_snapshot(g.id)
FROM groups g WHERE g.deleted_at IS NULL;

INSERT INTO activities (group_id, entity, entity_id, snapshot)
SELECT m.group_id, 'member', m.id, member_snapshot(m.id)
FROM group_members m JOIN groups g ON g.id = m.group_id
WHERE g.deleted_at IS NULL;

INSERT INTO activities (group_id, entity, entity_id, snapshot)
SELECT c.group_id, 'category', c.id, category_snapshot(c.id)
FROM categories c JOIN groups g ON g.id = c.group_id
WHERE g.deleted_at IS NULL AND c.deleted_at IS NULL;

INSERT INTO activities (group_id, entity, entity_id, snapshot)
SELECT e.group_id, 'expense', e.id, expense_snapshot(e.id)
FROM expenses e JOIN groups g ON g.id = e.group_id
WHERE g.deleted_at IS NULL AND e.deleted_at IS NULL;

INSERT INTO activities (group_id, entity, entity_id, snapshot)
SELECT s.group_id, 'payment', s.id, payment_snapshot(s.id)
FROM settlements s JOIN groups g ON g.id = s.group_id
WHERE g.deleted_at IS NULL AND s.deleted_at IS NULL;
