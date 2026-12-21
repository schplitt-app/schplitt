//! Unit tests for applying pushed mutations.

use std::sync::atomic::Ordering;

use uuid::Uuid;

use super::*;
use crate::ports::{NewGroup, Page};
use crate::testing::{InMemoryProcessedMutations, OTHER, Trip};

fn uuid(n: u128) -> Uuid {
    Uuid::from_u128(0x0190_0000_0000_7000_8000_0000_0000_0000 + n)
}

struct Outbox {
    trip: Trip,
    processed: Arc<InMemoryProcessedMutations>,
    apply: ApplyMutation,
}

impl Outbox {
    fn new(trip: Trip) -> Self {
        let processed = Arc::new(InMemoryProcessedMutations::default());
        let apply = ApplyMutation::new(
            trip.groups.clone(),
            trip.groups.clone(),
            trip.groups.clone(),
            trip.groups.clone(),
            trip.groups.clone(),
            trip.rates.clone(),
            processed.clone(),
        );
        Self {
            trip,
            processed,
            apply,
        }
    }

    fn mutation(&self, n: u128, change: Change) -> Mutation {
        Mutation {
            id: MutationId::from_uuid(uuid(n)),
            group: self.trip.id,
            change,
        }
    }

    fn dinner(&self, id: u128) -> Change {
        Change::AddExpense {
            id: ExpenseId::from_uuid(uuid(id)),
            details: self.trip.dinner(),
        }
    }

    async fn expenses(&self) -> Vec<domain::Expense> {
        let page: Page<_, _> =
            ExpenseRepository::list(self.trip.groups.as_ref(), self.trip.id, None, 100)
                .await
                .unwrap();
        page.items
    }
}

#[tokio::test]
async fn a_new_expense_keeps_the_id_the_client_gave_it() {
    let outbox = Outbox::new(Trip::trusting());
    let mutation = outbox.mutation(1, outbox.dinner(100));
    outbox
        .apply
        .execute(outbox.trip.bob.id, &mutation)
        .await
        .unwrap();
    let expenses = outbox.expenses().await;
    assert_eq!(expenses.len(), 1);
    assert_eq!(expenses[0].id, ExpenseId::from_uuid(uuid(100)));
    assert_eq!(expenses[0].created_by, Some(outbox.trip.bob_member.id));
}

#[tokio::test]
async fn a_mutation_sent_again_is_applied_once() {
    let outbox = Outbox::new(Trip::trusting());
    let trip = &outbox.trip;
    let dinner = trip.record(&trip.alice, &trip.dinner()).await;
    let delete = outbox.mutation(
        1,
        Change::DeleteExpense {
            id: dinner.id,
            version: dinner.version,
        },
    );
    outbox.apply.execute(trip.bob.id, &delete).await.unwrap();
    // The deleted expense would give `NotFound` if it were deleted again.
    outbox.apply.execute(trip.bob.id, &delete).await.unwrap();
    assert_eq!(outbox.expenses().await, []);
}

#[tokio::test]
async fn mutation_ids_are_scoped_to_their_user() {
    let outbox = Outbox::new(Trip::trusting());
    let trip = &outbox.trip;
    outbox
        .apply
        .execute(trip.alice.id, &outbox.mutation(1, outbox.dinner(100)))
        .await
        .unwrap();
    outbox
        .apply
        .execute(trip.bob.id, &outbox.mutation(1, outbox.dinner(101)))
        .await
        .unwrap();
    assert_eq!(outbox.expenses().await.len(), 2);
}

#[tokio::test]
async fn a_failed_mutation_is_tried_again() {
    let outbox = Outbox::new(Trip::trusting());
    let trip = &outbox.trip;
    let dinner = trip.record(&trip.alice, &trip.dinner()).await;
    let outdated = outbox.mutation(
        1,
        Change::DeleteExpense {
            id: dinner.id,
            version: dinner.version + 1,
        },
    );
    for _ in 0..2 {
        let result = outbox.apply.execute(trip.bob.id, &outdated).await;
        assert!(matches!(result, Err(GroupError::VersionConflict)));
    }
    assert!(!outbox.processed.contains(trip.bob.id, outdated.id));
}

#[tokio::test]
async fn an_expense_applied_but_not_recorded_counts_as_applied() {
    let outbox = Outbox::new(Trip::trusting());
    let trip = &outbox.trip;
    let mutation = outbox.mutation(1, outbox.dinner(100));
    outbox.processed.broken.store(true, Ordering::SeqCst);
    let lost = outbox.apply.execute(trip.bob.id, &mutation).await;
    assert!(matches!(lost, Err(GroupError::Storage(_))));
    outbox.processed.broken.store(false, Ordering::SeqCst);

    outbox.apply.execute(trip.bob.id, &mutation).await.unwrap();
    assert_eq!(outbox.expenses().await.len(), 1);
    assert!(outbox.processed.contains(trip.bob.id, mutation.id));
}

#[tokio::test]
async fn an_expense_applied_but_not_recorded_is_not_checked_again() {
    let outbox = Outbox::new(Trip::trusting());
    let trip = &outbox.trip;
    let fuel = AddCategory::new(trip.groups.clone(), trip.groups.clone())
        .execute(
            trip.alice.id,
            trip.id,
            None,
            &CategoryName::parse("Fuel").unwrap(),
            None,
        )
        .await
        .unwrap();
    let mut details = trip.dinner();
    details.category = Some(fuel.id);
    let mutation = outbox.mutation(
        1,
        Change::AddExpense {
            id: ExpenseId::from_uuid(uuid(100)),
            details,
        },
    );
    outbox.processed.broken.store(true, Ordering::SeqCst);
    let lost = outbox.apply.execute(trip.bob.id, &mutation).await;
    assert!(matches!(lost, Err(GroupError::Storage(_))));
    outbox.processed.broken.store(false, Ordering::SeqCst);
    // Sent again with a category that is gone by now.
    DeleteCategory::new(trip.groups.clone(), trip.groups.clone())
        .execute(trip.alice.id, trip.id, fuel.id, fuel.version)
        .await
        .unwrap();

    outbox.apply.execute(trip.bob.id, &mutation).await.unwrap();
    assert_eq!(outbox.expenses().await.len(), 1);
}

#[tokio::test]
async fn an_id_taken_in_another_group_is_refused() {
    let outbox = Outbox::new(Trip::trusting());
    let trip = &outbox.trip;
    let flat = trip.groups.seed(
        &NewGroup {
            id: None,
            owner_member: None,
            name: Name::parse("Flat").unwrap(),
            base_currency: domain::Currency::from_code("EUR").unwrap(),
            permissions: domain::GroupPermissions::default(),
            categories: Vec::new(),
        },
        &trip.alice,
    );
    let in_flat = Mutation {
        id: MutationId::from_uuid(uuid(1)),
        group: flat.group.id,
        change: Change::AddCategory {
            id: CategoryId::from_uuid(uuid(100)),
            name: CategoryName::parse("Fuel").unwrap(),
            icon: None,
        },
    };
    outbox.apply.execute(trip.alice.id, &in_flat).await.unwrap();
    let in_trip = outbox.mutation(
        2,
        Change::AddCategory {
            id: CategoryId::from_uuid(uuid(100)),
            name: CategoryName::parse("Fuel").unwrap(),
            icon: None,
        },
    );
    let result = outbox.apply.execute(trip.alice.id, &in_trip).await;
    assert!(matches!(result, Err(GroupError::IdTaken)));
}

#[tokio::test]
async fn mutations_need_the_same_permissions_as_online() {
    let outbox = Outbox::new(Trip::strict());
    let trip = &outbox.trip;
    let dave = outbox.mutation(
        1,
        Change::AddPlaceholder {
            id: MemberId::from_uuid(uuid(100)),
            name: Name::parse("Dave").unwrap(),
        },
    );
    let refused = outbox.apply.execute(trip.bob.id, &dave).await;
    assert!(matches!(refused, Err(GroupError::Forbidden)));
    let stranger = outbox.apply.execute(trip.mallory.id, &dave).await;
    assert!(matches!(stranger, Err(GroupError::NotFound)));
    outbox.apply.execute(trip.alice.id, &dave).await.unwrap();
    let members = trip.groups.group_now(trip.id).members;
    assert!(
        members
            .iter()
            .any(|member| member.id == MemberId::from_uuid(uuid(100)))
    );
}

#[tokio::test]
async fn expenses_whose_category_was_deleted_are_saved_without_it() {
    let outbox = Outbox::new(Trip::trusting());
    let trip = &outbox.trip;
    DeleteCategory::new(trip.groups.clone(), trip.groups.clone())
        .execute(trip.alice.id, trip.id, OTHER, 1)
        .await
        .unwrap();
    let mut details = trip.dinner();
    details.category = Some(OTHER);
    let id = ExpenseId::from_uuid(uuid(100));
    let add = Change::AddExpense {
        id,
        details: details.clone(),
    };
    outbox
        .apply
        .execute(trip.bob.id, &outbox.mutation(1, add))
        .await
        .unwrap();
    let update = Change::UpdateExpense {
        id,
        version: 1,
        details,
    };
    outbox
        .apply
        .execute(trip.bob.id, &outbox.mutation(2, update))
        .await
        .unwrap();

    let expenses = outbox.expenses().await;
    assert_eq!(expenses.len(), 1);
    assert_eq!(expenses[0].version, 2);
    assert_eq!(expenses[0].details.category, None);
}
