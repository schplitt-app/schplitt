-- Categories belong to their group (ADR 0005). Until now every group
-- shared twelve built-in categories that clients translated; from now on a
-- group starts with the categories the host predefines (CATEGORIES_FILE),
-- copied in its creator's language, and changes them like any other.
--
-- * icon is a key such as 'fuel' that clients map to their icon sets
--   (api/category-icons.json); NULL shows the tag. The database checks
--   only its form, so newer clients can add icons.
-- * template names the host's category a group's category was copied
--   from. Older clients still send the built-in categories' fixed IDs;
--   check_expense_category takes such an expense to the group's copy of
--   that key, or saves it without a category if the group has none.
-- * Every group gets a copy of the twelve, named in the language of its
--   first owner (German or English), unless it already has a category of
--   that name; its expenses move to the copy or to that category, which
--   then counts as the copy. A group
--   gets them as a whole: the copies have no creator, and neither the
--   change log nor the activity log shows them as news. The moved
--   expenses keep their version, so changes clients made offline still
--   apply; change_log names them, so the next pull brings them. Hidden
--   snapshots keep the next diffs right.
-- * The built-in rows stay for the activity log, which names them in
--   older snapshots, and for older clients; groups no longer list them.
-- * A group's categories made when it is created, like its creator
--   joining, are part of creating it, not news of their own.

ALTER TABLE categories
    ADD COLUMN icon text CHECK (icon ~ '^[a-z][a-z0-9_]{0,29}$'),
    ADD COLUMN template text CHECK (template ~ '^[a-z][a-z0-9_]{0,49}$'),
    ADD CONSTRAINT categories_icon_and_template_only_in_groups
        CHECK (group_id IS NOT NULL OR (icon IS NULL AND template IS NULL));

CREATE OR REPLACE FUNCTION check_expense_category() RETURNS trigger
LANGUAGE plpgsql AS $$
DECLARE
    v_key text;
BEGIN
    -- A built-in category of older clients: the group's copy, if any.
    SELECT key INTO v_key FROM categories WHERE id = NEW.category_id AND group_id IS NULL;
    IF v_key IS NOT NULL THEN
        NEW.category_id := (
            SELECT c.id FROM categories c
            WHERE c.group_id = NEW.group_id AND c.template = v_key AND c.deleted_at IS NULL
            ORDER BY c.id LIMIT 1);
    END IF;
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
    IF NOT EXISTS (
        SELECT 1 FROM categories
        WHERE id = NEW.category_id AND group_id = NEW.group_id AND deleted_at IS NULL
        FOR SHARE
    ) THEN
        RAISE EXCEPTION 'category % is not available in group %', NEW.category_id, NEW.group_id
            USING ERRCODE = 'foreign_key_violation';
    END IF;
    RETURN NEW;
END
$$;

-- As in the migration account_deletion, but categories made with their
-- group are hidden too.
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
        END IF;
        -- The creator joining the group they create, and the categories it
        -- starts with, are part of that.
        IF v_entity IN ('member', 'category') AND EXISTS (
            SELECT 1 FROM activities a
            WHERE a.tx = pg_current_xact_id() AND a.entity = 'group'
              AND a.entity_id = v_group AND a.event = 'created'
        ) THEN
            v_event := NULL;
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

-- Every group's copies, and where its expenses go.
CREATE TEMPORARY TABLE builtin_names (key text, icon text, de text, en text) ON COMMIT DROP;
INSERT INTO builtin_names VALUES
    ('groceries', 'basket', 'Lebensmittel', 'Groceries'),
    ('restaurants', 'restaurant', 'Restaurant & Café', 'Restaurants & cafés'),
    ('transport', 'bus', 'Verkehr', 'Transport'),
    ('accommodation', 'bed', 'Unterkunft', 'Accommodation'),
    ('activities', 'ticket', 'Freizeit', 'Activities'),
    ('shopping', 'bag', 'Einkäufe', 'Shopping'),
    ('household', 'home', 'Haushalt', 'Household'),
    ('rent', 'key', 'Miete', 'Rent'),
    ('utilities', 'bolt', 'Nebenkosten', 'Utilities'),
    ('health', 'health', 'Gesundheit', 'Health'),
    ('gifts', 'gift', 'Geschenke', 'Gifts'),
    ('other', 'tag', 'Sonstiges', 'Other');

CREATE TEMPORARY TABLE group_languages ON COMMIT DROP AS
SELECT g.id AS group_id,
       CASE WHEN (
           SELECT u.locale FROM group_members m JOIN users u ON u.id = m.user_id
           WHERE m.group_id = g.id AND m.role = 'owner'
           ORDER BY m.created_at, m.id LIMIT 1
       ) LIKE 'de%' THEN 'de' ELSE 'en' END AS language
FROM groups g;

ALTER TABLE categories DISABLE TRIGGER categories_record_activity;
ALTER TABLE expenses DISABLE TRIGGER expenses_category_in_group;
ALTER TABLE expenses DISABLE TRIGGER expenses_log_change;
ALTER TABLE expenses DISABLE TRIGGER expenses_record_activity;

INSERT INTO categories (group_id, name, icon, template)
SELECT l.group_id, CASE l.language WHEN 'de' THEN n.de ELSE n.en END, n.icon, n.key
FROM group_languages l CROSS JOIN builtin_names n
ON CONFLICT (group_id, lower(name)) WHERE deleted_at IS NULL DO NOTHING;

-- A category the group had already with a copy's name takes its place,
-- also for older clients.
UPDATE categories c SET template = n.key
FROM group_languages l, builtin_names n
WHERE c.group_id = l.group_id AND c.template IS NULL AND c.deleted_at IS NULL
  AND lower(c.name) = lower(CASE l.language WHEN 'de' THEN n.de ELSE n.en END);

-- The copies, as the activity log's starting point.
INSERT INTO activities (group_id, entity, entity_id, snapshot)
SELECT c.group_id, 'category', c.id, category_snapshot(c.id)
FROM categories c WHERE c.template IS NOT NULL;

CREATE TEMPORARY TABLE category_moves ON COMMIT DROP AS
SELECT l.group_id, b.id AS old_id, (
           SELECT c.id FROM categories c
           WHERE c.group_id = l.group_id AND c.deleted_at IS NULL
             AND lower(c.name) = lower(CASE l.language WHEN 'de' THEN n.de ELSE n.en END)
       ) AS new_id
FROM group_languages l
CROSS JOIN builtin_names n
JOIN categories b ON b.key = n.key AND b.group_id IS NULL;

CREATE TEMPORARY TABLE moved_expenses ON COMMIT DROP AS
WITH moved AS (
    UPDATE expenses e SET category_id = m.new_id
    FROM category_moves m
    WHERE e.group_id = m.group_id AND e.category_id = m.old_id
    RETURNING e.id, e.group_id, e.deleted_at
)
SELECT * FROM moved;

-- For the next pull; without an event nobody is notified.
INSERT INTO change_log (group_id, entity, entity_id)
SELECT group_id, 'expense', id FROM moved_expenses
ON CONFLICT DO NOTHING;

INSERT INTO activities (group_id, entity, entity_id, snapshot)
SELECT group_id, 'expense', id, expense_snapshot(id)
FROM moved_expenses WHERE deleted_at IS NULL;

ALTER TABLE categories ENABLE TRIGGER categories_record_activity;
ALTER TABLE expenses ENABLE TRIGGER expenses_category_in_group;
ALTER TABLE expenses ENABLE TRIGGER expenses_log_change;
ALTER TABLE expenses ENABLE TRIGGER expenses_record_activity;
