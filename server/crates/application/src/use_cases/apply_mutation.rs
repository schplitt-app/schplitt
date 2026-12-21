//! Use case: apply a change a client made offline and pushed from its
//! outbox (ADR 0007). Each change goes through the use case
//! that makes it online, with the same permission checks and versions.

use std::sync::Arc;

use domain::{
    CategoryIcon, CategoryId, CategoryName, ExpenseDetails, ExpenseId, GroupId, MemberId, Name,
    PaymentDetails, PaymentId, ReceiptId, UserId,
};

use crate::policies::GroupAccess;
use crate::ports::{
    CategoryRepository, ExpenseRepository, GroupRepository, MutationId, PaymentRepository,
    ProcessedMutationRepository, ReceiptRepository, ReferenceRateRepository,
};
use crate::use_cases::{
    AddCategory, AddExpense, AddPayment, AddPlaceholder, DeleteCategory, DeleteExpense,
    DeletePayment, DeleteReceipt, GroupError, RemoveMember, RenameCategory, RestoreCategory,
    UpdateExpense, UpdatePayment,
};

/// A change from a client's outbox. New expenses, payments, categories
/// and placeholders come with the ID the client gave them.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct Mutation {
    pub id: MutationId,
    pub group: GroupId,
    pub change: Change,
}

/// What a mutation changes.
#[derive(Debug, Clone, PartialEq, Eq)]
pub enum Change {
    AddExpense {
        id: ExpenseId,
        details: ExpenseDetails,
    },
    UpdateExpense {
        id: ExpenseId,
        version: i64,
        details: ExpenseDetails,
    },
    DeleteExpense {
        id: ExpenseId,
        version: i64,
    },
    AddPayment {
        id: PaymentId,
        details: PaymentDetails,
    },
    UpdatePayment {
        id: PaymentId,
        version: i64,
        details: PaymentDetails,
    },
    DeletePayment {
        id: PaymentId,
        version: i64,
    },
    AddCategory {
        id: CategoryId,
        name: CategoryName,
        icon: Option<CategoryIcon>,
    },
    RenameCategory {
        id: CategoryId,
        version: i64,
        name: CategoryName,
        icon: Option<CategoryIcon>,
    },
    DeleteCategory {
        id: CategoryId,
        version: i64,
    },
    /// Brings back a built-in category the group deleted.
    RestoreCategory {
        id: CategoryId,
    },
    AddPlaceholder {
        id: MemberId,
        name: Name,
    },
    /// Removes a member; as `removeMember` online. Uploading a local group
    /// needs it for placeholders removed there.
    RemoveMember {
        id: MemberId,
        version: i64,
    },
    /// Receipts are uploaded online, but may be deleted offline.
    DeleteReceipt {
        expense: ExpenseId,
        id: ReceiptId,
        version: i64,
    },
}

impl Change {
    /// The same expense without its category; `None` for other changes.
    fn without_category(&self) -> Option<Self> {
        let mut change = self.clone();
        match &mut change {
            Self::AddExpense { details, .. } | Self::UpdateExpense { details, .. } => {
                details.category = None;
                Some(change)
            }
            _ => None,
        }
    }
}

pub struct ApplyMutation {
    groups: Arc<dyn GroupRepository>,
    categories: Arc<dyn CategoryRepository>,
    expenses: Arc<dyn ExpenseRepository>,
    payments: Arc<dyn PaymentRepository>,
    receipts: Arc<dyn ReceiptRepository>,
    rates: Arc<dyn ReferenceRateRepository>,
    processed: Arc<dyn ProcessedMutationRepository>,
}

impl ApplyMutation {
    #[must_use]
    pub fn new(
        groups: Arc<dyn GroupRepository>,
        categories: Arc<dyn CategoryRepository>,
        expenses: Arc<dyn ExpenseRepository>,
        payments: Arc<dyn PaymentRepository>,
        receipts: Arc<dyn ReceiptRepository>,
        rates: Arc<dyn ReferenceRateRepository>,
        processed: Arc<dyn ProcessedMutationRepository>,
    ) -> Self {
        Self {
            groups,
            categories,
            expenses,
            payments,
            receipts,
            rates,
            processed,
        }
    }

    /// Applies the mutation unless it was applied before. A mutation that
    /// failed is not recorded: sent again, it is tried again. The same
    /// mutation sent twice at once is applied by one request after the
    /// other.
    ///
    /// A new expense, payment, category or placeholder whose ID is taken
    /// within the group counts as applied: the client sent it again after
    /// it was applied, but before that was recorded. It is not checked
    /// again, as what it names may have changed since.
    ///
    /// An expense whose category was deleted since it was recorded is saved
    /// without one, as the deletion would have left it: refusing it would
    /// cost the user the whole entry.
    ///
    /// # Errors
    ///
    /// The error of the use case that makes the change; see
    /// [`GroupError`].
    pub async fn execute(&self, user: UserId, mutation: &Mutation) -> Result<(), GroupError> {
        let claim = self.processed.claim(user, mutation.id).await?;
        if claim.was_applied() {
            return Ok(());
        }
        let (group, change) = (mutation.group, &mutation.change);
        if !self.exists(user, group, change).await? {
            let mut applied = self.apply(user, group, change).await;
            if matches!(applied, Err(GroupError::UnknownCategory))
                && let Some(change) = change.without_category()
            {
                applied = self.apply(user, group, &change).await;
            }
            match applied {
                Ok(()) => {}
                Err(GroupError::IdTaken) if self.exists(user, group, change).await? => {}
                Err(error) => return Err(error),
            }
        }
        Ok(claim.record().await?)
    }

    async fn apply(&self, user: UserId, group: GroupId, change: &Change) -> Result<(), GroupError> {
        let (groups, categories) = (self.groups.clone(), self.categories.clone());
        let (expenses, payments, rates) = (
            self.expenses.clone(),
            self.payments.clone(),
            self.rates.clone(),
        );
        match change {
            Change::AddExpense { id, details } => {
                AddExpense::new(groups, expenses, rates)
                    .execute(user, group, Some(*id), details)
                    .await?;
            }
            Change::UpdateExpense {
                id,
                version,
                details,
            } => {
                UpdateExpense::new(groups, expenses, rates)
                    .execute(user, group, *id, *version, details)
                    .await?;
            }
            Change::DeleteExpense { id, version } => {
                DeleteExpense::new(groups, expenses)
                    .execute(user, group, *id, *version)
                    .await?;
            }
            Change::AddPayment { id, details } => {
                AddPayment::new(groups, payments, rates)
                    .execute(user, group, Some(*id), details)
                    .await?;
            }
            Change::UpdatePayment {
                id,
                version,
                details,
            } => {
                UpdatePayment::new(groups, payments, rates)
                    .execute(user, group, *id, *version, details)
                    .await?;
            }
            Change::DeletePayment { id, version } => {
                DeletePayment::new(groups, payments)
                    .execute(user, group, *id, *version)
                    .await?;
            }
            Change::AddCategory { id, name, icon } => {
                AddCategory::new(groups, categories)
                    .execute(user, group, Some(*id), name, icon.as_ref())
                    .await?;
            }
            Change::RenameCategory {
                id,
                version,
                name,
                icon,
            } => {
                RenameCategory::new(groups, categories)
                    .execute(user, group, *id, *version, name, icon.as_ref())
                    .await?;
            }
            Change::DeleteCategory { id, version } => {
                DeleteCategory::new(groups, categories)
                    .execute(user, group, *id, *version)
                    .await?;
            }
            Change::RestoreCategory { id } => {
                RestoreCategory::new(groups, categories)
                    .execute(user, group, *id)
                    .await?;
            }
            Change::AddPlaceholder { id, name } => {
                AddPlaceholder::new(groups)
                    .execute(user, group, Some(*id), name)
                    .await?;
            }
            Change::RemoveMember { id, version } => {
                RemoveMember::new(groups)
                    .execute(user, group, *id, *version)
                    .await?;
            }
            Change::DeleteReceipt {
                expense,
                id,
                version,
            } => {
                DeleteReceipt::new(groups, expenses, self.receipts.clone())
                    .execute(user, group, *expense, *id, *version)
                    .await?;
            }
        }
        Ok(())
    }

    /// Whether what `change` adds exists in the group and is not deleted,
    /// for a member of the group; others must not learn about it.
    async fn exists(
        &self,
        user: UserId,
        group: GroupId,
        change: &Change,
    ) -> Result<bool, GroupError> {
        let adds = matches!(
            change,
            Change::AddExpense { .. }
                | Change::AddPayment { .. }
                | Change::AddCategory { .. }
                | Change::AddPlaceholder { .. }
        );
        if !adds {
            return Ok(false);
        }
        let Some(current) = self.groups.find(group).await? else {
            return Ok(false);
        };
        if GroupAccess::of(user, &current).is_none() {
            return Ok(false);
        }
        Ok(match change {
            Change::AddExpense { id, .. } => self.expenses.find(group, *id).await?.is_some(),
            Change::AddPayment { id, .. } => self.payments.find(group, *id).await?.is_some(),
            Change::AddCategory { id, .. } => self
                .categories
                .find(group, *id)
                .await?
                .is_some_and(|category| !category.is_built_in()),
            Change::AddPlaceholder { id, .. } => current.member(*id).is_some(),
            _ => false,
        })
    }
}

#[cfg(test)]
mod tests;
