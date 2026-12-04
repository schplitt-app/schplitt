-- Indexes for expenses (ADR 0015).
--
-- * Lists page through a group's expenses from the newest date to the
--   oldest, and within a day by ID. The index covers that order, so
--   every page reads only its own rows. It replaces the index on
--   (group_id, spent_on).
-- * A group shows removed members while they still pay for an expense;
--   finding those needs the payer per group, as expense_shares already
--   has for participants.

CREATE INDEX expenses_group_id_spent_on_id_idx ON expenses (group_id, spent_on, id);
DROP INDEX expenses_group_id_spent_on_idx;

CREATE INDEX expenses_group_id_payer_id_idx ON expenses (group_id, payer_id);
