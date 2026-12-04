-- Categories (ADR 0014): a group's own categories need distinct names,
-- and a deleted category disappears from the expenses that used it.
--
-- * Names of a group's categories that are not deleted are unique,
--   ignoring case, so a list never shows "Fuel" twice. Built-in ones have
--   no name; clients show them in the user's language.
-- * Expenses may only use categories that are not deleted. Deleting a
--   category clears it from its expenses in the same transaction. The
--   check locks a group's own category with FOR SHARE, so an expense saved
--   while the category is being deleted either waits and is refused, or
--   makes the deletion wait and is then cleared with the others. An
--   expense that keeps its category is not checked again.

CREATE UNIQUE INDEX categories_group_id_name_key
    ON categories (group_id, lower(name))
    WHERE deleted_at IS NULL;

CREATE OR REPLACE FUNCTION check_expense_category() RETURNS trigger
LANGUAGE plpgsql AS $$
BEGIN
    -- An expense that keeps its category needs no check: deleting the
    -- category clears it anyway. Locking here would deadlock with that
    -- deletion, which locks the category before the expenses, while
    -- this update already holds the expense. Built-in categories never
    -- change, so they need no lock either.
    IF NEW.category_id IS NULL
        OR (TG_OP = 'UPDATE' AND NEW.category_id = OLD.category_id
            AND NEW.group_id = OLD.group_id)
        OR EXISTS (
            SELECT 1 FROM categories WHERE id = NEW.category_id AND group_id IS NULL
        )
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
