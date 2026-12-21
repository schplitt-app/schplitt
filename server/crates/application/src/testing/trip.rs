//! A group to test with: Alice owns it, Bob is a member with an account
//! and Carol a placeholder; it has the categories [`GROCERIES`] and
//! [`OTHER`] from the host's templates.

use std::sync::Arc;

use chrono::NaiveDate;
use domain::{
    AgentAccess, CategoryName, Currency, Expense, ExpenseDetails, ExpenseTitle, GroupId,
    GroupPermissions, Member, Money, Name, Payers, Payment, PaymentDetails, Role, Split, User,
};

use crate::ports::{NewCategory, NewGroup};
use crate::testing::{GROCERIES, InMemoryGroupRepository, InMemoryReferenceRates, OTHER, user};
use crate::use_cases::{AddExpense, AddPayment};

pub struct Trip {
    pub groups: Arc<InMemoryGroupRepository>,
    /// The ECB's rates of Friday, 30 October 2026.
    pub rates: Arc<InMemoryReferenceRates>,
    pub id: GroupId,
    pub alice: User,
    pub bob: User,
    /// Someone who is not a member.
    pub mallory: User,
    pub alice_member: Member,
    pub bob_member: Member,
    pub carol: Member,
}

impl Trip {
    /// # Panics
    ///
    /// Never; the names are valid.
    #[must_use]
    pub fn new(permissions: GroupPermissions) -> Self {
        let groups = Arc::new(InMemoryGroupRepository::default());
        let alice = user(1, "Alice");
        let bob = user(2, "Bob");
        let created = groups.seed(
            &NewGroup {
                id: None,
                owner_member: None,
                name: Name::parse("Trip").unwrap(),
                base_currency: Currency::from_code("EUR").unwrap(),
                permissions,
                categories: [
                    (GROCERIES, "Groceries", "groceries"),
                    (OTHER, "Other", "other"),
                ]
                .into_iter()
                .map(|(id, name, key)| NewCategory {
                    id: Some(id),
                    name: CategoryName::parse(name).unwrap(),
                    icon: None,
                    template: Some(key.to_owned()),
                })
                .collect(),
            },
            &alice,
        );
        let id = created.group.id;
        let bob_member = groups.add_user(id, &bob, Role::Member);
        let carol = groups.add_placeholder_now(id, "Carol");
        Self {
            groups,
            rates: Arc::default(),
            id,
            alice,
            bob,
            mallory: user(3, "Mallory"),
            alice_member: created.members[0].clone(),
            bob_member,
            carol,
        }
    }

    /// The default permissions: members may do everything.
    #[must_use]
    pub fn trusting() -> Self {
        Self::new(GroupPermissions::default())
    }

    /// Members may not manage members.
    #[must_use]
    pub fn strict() -> Self {
        Self::new(GroupPermissions {
            members_can_invite: false,
            members_can_manage_members: false,
            members_can_edit_all_entries: false,
            ai_access: AgentAccess::EditAll,
        })
    }

    /// 90 € for dinner on 1 November 2026, paid by Alice and split
    /// equally among Alice, Bob and Carol.
    ///
    /// # Panics
    ///
    /// Never; the values are valid.
    #[must_use]
    pub fn dinner(&self) -> ExpenseDetails {
        ExpenseDetails {
            title: ExpenseTitle::parse("Dinner").unwrap(),
            category: None,
            spent_on: NaiveDate::from_ymd_opt(2026, 11, 1).unwrap(),
            amount: Money::new(9_000, Currency::from_code("EUR").unwrap()),
            rate: None,
            payers: Payers::one(
                self.alice_member.id,
                Money::new(9_000, Currency::from_code("EUR").unwrap()),
            )
            .unwrap(),
            split: Split::Equal(vec![
                self.alice_member.id,
                self.bob_member.id,
                self.carol.id,
            ]),
            note: None,
        }
    }

    /// [`Trip::dinner`] for another amount, in any currency, still paid
    /// by Alice alone.
    ///
    /// # Panics
    ///
    /// If `amount` is not positive.
    #[must_use]
    pub fn dinner_of(&self, amount: Money) -> ExpenseDetails {
        ExpenseDetails {
            amount,
            payers: Payers::one(self.alice_member.id, amount).unwrap(),
            ..self.dinner()
        }
    }

    /// Records the expense as `by`.
    ///
    /// # Panics
    ///
    /// If recording fails.
    pub async fn record(&self, by: &User, details: &ExpenseDetails) -> Expense {
        AddExpense::new(self.groups.clone(), self.groups.clone(), self.rates.clone())
            .execute(by.id, self.id, None, details)
            .await
            .unwrap()
    }

    /// Bob pays Alice 30 € on 2 November 2026.
    ///
    /// # Panics
    ///
    /// Never; the values are valid.
    #[must_use]
    pub fn transfer(&self) -> PaymentDetails {
        PaymentDetails {
            from: self.bob_member.id,
            to: self.alice_member.id,
            amount: Money::new(3_000, Currency::from_code("EUR").unwrap()),
            rate: None,
            paid_on: NaiveDate::from_ymd_opt(2026, 11, 2).unwrap(),
            note: None,
        }
    }

    /// Records the payment as `by`.
    ///
    /// # Panics
    ///
    /// If recording fails.
    pub async fn pay(&self, by: &User, details: &PaymentDetails) -> Payment {
        AddPayment::new(self.groups.clone(), self.groups.clone(), self.rates.clone())
            .execute(by.id, self.id, None, details)
            .await
            .unwrap()
    }
}
