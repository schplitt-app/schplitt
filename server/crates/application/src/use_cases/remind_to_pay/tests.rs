//! Unit tests for payment reminders. After the dinner, Bob and Carol (a
//! placeholder) each owe Alice 30 €.

use std::sync::atomic::Ordering;

use chrono::TimeDelta;
use domain::ReminderTarget;

use super::*;
use crate::testing::{NOW, Trip, user};
use crate::use_cases::ListReminders;

fn remind(trip: &Trip) -> RemindToPay {
    RemindToPay::new(
        trip.groups.clone(),
        trip.groups.clone(),
        trip.groups.clone(),
    )
}

async fn after_dinner() -> Trip {
    let trip = Trip::trusting();
    trip.record(&trip.alice, &trip.dinner()).await;
    trip
}

#[tokio::test]
async fn a_creditor_reminds_a_debtor() {
    let trip = after_dinner().await;
    let sent = remind(&trip)
        .execute(
            trip.alice.id,
            trip.id,
            ReminderTarget::One(trip.bob_member.id),
        )
        .await
        .unwrap();
    assert_eq!(
        sent,
        [SentReminder {
            member: trip.bob_member.id,
            sent_at: NOW
        }]
    );
    assert_eq!(
        trip.groups.reminders(),
        [(trip.id, trip.alice_member.id, trip.bob_member.id)]
    );
}

#[tokio::test]
async fn a_debtor_cannot_remind_their_creditor() {
    let trip = after_dinner().await;
    let error = remind(&trip)
        .execute(
            trip.bob.id,
            trip.id,
            ReminderTarget::One(trip.alice_member.id),
        )
        .await
        .unwrap_err();
    assert!(matches!(error, GroupError::NothingOwed), "{error:?}");
    assert_eq!(trip.groups.reminders(), []);
}

#[tokio::test]
async fn placeholders_are_not_reminded() {
    let trip = after_dinner().await;
    let error = remind(&trip)
        .execute(trip.alice.id, trip.id, ReminderTarget::One(trip.carol.id))
        .await
        .unwrap_err();
    assert!(matches!(error, GroupError::NotRemindable), "{error:?}");
}

#[tokio::test]
async fn any_member_asks_every_debtor_with_an_account() {
    let trip = after_dinner().await;
    // Bob owes, so asking everyone leaves only himself out: nobody is left.
    let error = remind(&trip)
        .execute(trip.bob.id, trip.id, ReminderTarget::Everyone)
        .await
        .unwrap_err();
    assert!(matches!(error, GroupError::NothingOwed), "{error:?}");
    let sent = remind(&trip)
        .execute(trip.alice.id, trip.id, ReminderTarget::Everyone)
        .await
        .unwrap();
    assert_eq!(
        sent.iter().map(|r| r.member).collect::<Vec<_>>(),
        [trip.bob_member.id]
    );
}

#[tokio::test]
async fn a_settled_group_has_nobody_to_remind() {
    let trip = Trip::trusting();
    let error = remind(&trip)
        .execute(trip.alice.id, trip.id, ReminderTarget::Everyone)
        .await
        .unwrap_err();
    assert!(matches!(error, GroupError::NothingOwed), "{error:?}");
}

#[tokio::test]
async fn the_same_person_is_reminded_once_a_day() {
    let trip = after_dinner().await;
    let bob = ReminderTarget::One(trip.bob_member.id);
    remind(&trip)
        .execute(trip.alice.id, trip.id, bob)
        .await
        .unwrap();

    trip.groups.advance_clock(TimeDelta::hours(20));
    for target in [bob, ReminderTarget::Everyone] {
        let error = remind(&trip)
            .execute(trip.alice.id, trip.id, target)
            .await
            .unwrap_err();
        assert!(
            matches!(error, GroupError::RemindedRecently(wait) if wait == TimeDelta::hours(4)),
            "{error:?}"
        );
    }

    trip.groups.advance_clock(TimeDelta::hours(4));
    remind(&trip)
        .execute(trip.alice.id, trip.id, bob)
        .await
        .unwrap();
    assert_eq!(trip.groups.reminders().len(), 2);
}

#[tokio::test]
async fn senders_see_their_recent_reminders() {
    let trip = after_dinner().await;
    let list = ListReminders::new(trip.groups.clone(), trip.groups.clone());
    remind(&trip)
        .execute(trip.alice.id, trip.id, ReminderTarget::Everyone)
        .await
        .unwrap();
    let mine = list.execute(trip.alice.id, trip.id).await.unwrap();
    assert_eq!(
        mine,
        [SentReminder {
            member: trip.bob_member.id,
            sent_at: NOW
        }]
    );
    assert_eq!(list.execute(trip.bob.id, trip.id).await.unwrap(), []);

    trip.groups.advance_clock(TimeDelta::hours(24));
    assert_eq!(list.execute(trip.alice.id, trip.id).await.unwrap(), []);
}

#[tokio::test]
async fn strangers_learn_nothing() {
    let trip = after_dinner().await;
    let error = remind(&trip)
        .execute(trip.mallory.id, trip.id, ReminderTarget::Everyone)
        .await
        .unwrap_err();
    assert!(matches!(error, GroupError::NotFound), "{error:?}");
    let error = ListReminders::new(trip.groups.clone(), trip.groups.clone())
        .execute(user(3, "Mallory").id, trip.id)
        .await
        .unwrap_err();
    assert!(matches!(error, GroupError::NotFound), "{error:?}");
}

#[tokio::test]
async fn nothing_is_recorded_when_the_storage_fails() {
    let trip = after_dinner().await;
    trip.groups.broken.store(true, Ordering::SeqCst);
    let error = remind(&trip)
        .execute(trip.alice.id, trip.id, ReminderTarget::Everyone)
        .await
        .unwrap_err();
    assert!(matches!(error, GroupError::Storage(_)), "{error:?}");
}
