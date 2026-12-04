-- Several payers per expense (ADR 0039, supersedes ADR 0008).
--
-- * expense_payers holds every member who paid for an expense and how
--   much, as entered and in the base currency, like expense_shares: the
--   rows belong to their expense and are replaced with it, so they carry
--   no version of their own.
-- * Each existing expense gets its payer with the full amount; then
--   expenses.payer_id goes, with its foreign key and index.

CREATE TABLE expense_payers (
    group_id    uuid   NOT NULL,
    expense_id  uuid   NOT NULL,
    member_id   uuid   NOT NULL,
    amount      bigint NOT NULL CHECK (amount > 0),
    base_amount bigint NOT NULL CHECK (base_amount >= 0),
    PRIMARY KEY (expense_id, member_id),
    FOREIGN KEY (group_id, expense_id) REFERENCES expenses (group_id, id) ON DELETE CASCADE,
    FOREIGN KEY (group_id, member_id) REFERENCES group_members (group_id, id)
);
CREATE INDEX expense_payers_group_id_member_id_idx ON expense_payers (group_id, member_id);

INSERT INTO expense_payers (group_id, expense_id, member_id, amount, base_amount)
SELECT group_id, id, payer_id, amount, base_amount FROM expenses;

ALTER TABLE expenses DROP COLUMN payer_id;
