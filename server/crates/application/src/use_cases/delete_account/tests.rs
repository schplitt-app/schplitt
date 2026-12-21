//! Unit tests for deleting an account.

use std::sync::atomic::Ordering;

use domain::{Currency, GroupPermissions, Name, Role};

use super::*;
use crate::ports::NewGroup;
use crate::testing::{RecordingProviderAccounts, Trip, user};
use crate::use_cases::ListGroups;

fn use_case(trip: &Trip, provider: &Arc<RecordingProviderAccounts>) -> DeleteAccount {
    DeleteAccount::new(
        trip.groups.clone(),
        trip.groups.clone(),
        Some(provider.clone()),
    )
}

/// A group of Alice's own, with a placeholder only.
fn solo_group(trip: &Trip) -> Group {
    let created = trip.groups.seed(
        &NewGroup {
            id: None,
            owner_member: None,
            name: Name::parse("Solo").unwrap(),
            base_currency: Currency::from_code("EUR").unwrap(),
            permissions: GroupPermissions::default(),
            categories: Vec::new(),
        },
        &trip.alice,
    );
    trip.groups.add_placeholder_now(created.group.id, "Dora");
    created.group
}

#[tokio::test]
async fn members_stay_as_placeholders_with_their_name() {
    let trip = Trip::trusting();
    let provider = Arc::<RecordingProviderAccounts>::default();
    let deleted = use_case(&trip, &provider)
        .execute(trip.bob.id)
        .await
        .unwrap();

    assert_eq!(
        deleted,
        AccountDeleted {
            provider_account: true
        }
    );
    let group = trip.groups.group_now(trip.id);
    let bob = group.member(trip.bob_member.id).unwrap();
    assert_eq!((bob.user, bob.display_name.as_str()), (None, "Bob"));
    assert_eq!(provider.deleted().len(), 1);
    assert_eq!(
        provider.deleted()[0].subject,
        trip.bob.id.as_uuid().to_string()
    );
}

#[tokio::test]
async fn groups_without_another_account_are_deleted() {
    let trip = Trip::trusting();
    let solo = solo_group(&trip);
    let provider = Arc::<RecordingProviderAccounts>::default();
    // Erin owns the trip too, so Alice may go.
    trip.groups.add_user(trip.id, &user(4, "Erin"), Role::Owner);
    let delete = use_case(&trip, &provider);

    let preview = delete.preview(trip.alice.id).await.unwrap();
    assert_eq!(preview.deleted_groups, [solo]);
    assert_eq!(preview.blocking_groups, []);

    delete.execute(trip.alice.id).await.unwrap();
    let left = ListGroups::new(trip.groups.clone());
    let names: Vec<_> = left
        .execute(trip.bob.id)
        .await
        .unwrap()
        .into_iter()
        .map(|summary| summary.group.name.as_str().to_owned())
        .collect();
    assert_eq!(names, ["Trip"]);
}

#[tokio::test]
async fn the_only_owner_of_a_group_with_other_accounts_must_hand_it_over_first() {
    let trip = Trip::trusting();
    let provider = Arc::<RecordingProviderAccounts>::default();
    let delete = use_case(&trip, &provider);

    let preview = delete.preview(trip.alice.id).await.unwrap();
    assert_eq!(
        preview.blocking_groups,
        [trip.groups.group_now(trip.id).group]
    );
    let result = delete.execute(trip.alice.id).await;

    assert!(matches!(result, Err(DeleteAccountError::SoleOwner)));
    assert_eq!(provider.deleted(), []);
    let group = trip.groups.group_now(trip.id);
    assert_eq!(
        group.member_of_user(trip.alice.id).unwrap().role,
        Role::Owner
    );
}

#[tokio::test]
async fn nothing_is_deleted_if_the_provider_fails() {
    let trip = Trip::trusting();
    let provider = Arc::<RecordingProviderAccounts>::default();
    provider.unavailable.store(true, Ordering::SeqCst);

    let result = use_case(&trip, &provider).execute(trip.bob.id).await;

    assert!(matches!(
        result,
        Err(DeleteAccountError::ProviderUnavailable(_))
    ));
    let group = trip.groups.group_now(trip.id);
    assert!(group.member_of_user(trip.bob.id).is_some());
}

#[tokio::test]
async fn without_a_provider_only_schplitt_forgets_the_user() {
    let trip = Trip::trusting();
    let delete = DeleteAccount::new(trip.groups.clone(), trip.groups.clone(), None);

    assert!(!delete.preview(trip.bob.id).await.unwrap().provider_account);
    let deleted = delete.execute(trip.bob.id).await.unwrap();

    assert_eq!(
        deleted,
        AccountDeleted {
            provider_account: false
        }
    );
    assert!(
        trip.groups
            .group_now(trip.id)
            .member_of_user(trip.bob.id)
            .is_none()
    );
}

#[tokio::test]
async fn a_storage_failure_is_reported() {
    let trip = Trip::trusting();
    trip.groups.broken.store(true, Ordering::SeqCst);
    let provider = Arc::<RecordingProviderAccounts>::default();
    let result = use_case(&trip, &provider).execute(trip.bob.id).await;
    assert!(matches!(result, Err(DeleteAccountError::Storage(_))));
}
