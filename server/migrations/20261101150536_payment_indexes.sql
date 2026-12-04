-- Indexes for payments, stored in settlements, and balances (ADR 0016).
--
-- * Lists page through a group's payments like its expenses: newest date
--   first, then by ID. The index replaces the one on group_id alone.
-- * Balances and the removed members a group still shows look payments
--   up per sender and per receiver.

CREATE INDEX settlements_group_id_settled_on_id_idx ON settlements (group_id, settled_on, id);
DROP INDEX settlements_group_id_idx;

CREATE INDEX settlements_group_id_from_member_id_idx ON settlements (group_id, from_member_id);
CREATE INDEX settlements_group_id_to_member_id_idx ON settlements (group_id, to_member_id);
