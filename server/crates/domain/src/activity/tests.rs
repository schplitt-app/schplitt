use chrono::{NaiveDate, TimeZone, Utc};
use uuid::Uuid;

use super::*;
use crate::agent::AgentAccess;

const NONE: [ActivityField; 0] = [];

fn member(n: u128) -> MemberId {
    MemberId::from(Uuid::from_u128(n))
}

fn day(d: u32) -> NaiveDate {
    NaiveDate::from_ymd_opt(2026, 11, d).unwrap()
}

/// 90 € dinner on 1 November, paid by member 1, split equally by 1 and 2.
fn dinner() -> ExpenseSnapshot {
    ExpenseSnapshot {
        title: "Dinner".into(),
        category: None,
        spent_on: day(1),
        amount: 9000,
        currency: "EUR".into(),
        exchange_rate: None,
        base_amount: 9000,
        split_method: SplitMethod::Equal,
        note: None,
        payers: vec![SnapshotPayer {
            member: member(1),
            amount: 9000,
        }],
        shares: vec![
            SnapshotShare {
                member: member(1),
                amount: 4500,
                value: None,
            },
            SnapshotShare {
                member: member(2),
                amount: 4500,
                value: None,
            },
        ],
    }
}

fn changes(before: ExpenseSnapshot, after: ExpenseSnapshot) -> Vec<ActivityField> {
    Snapshot::Expense(after).changes_from(&Snapshot::Expense(before))
}

#[test]
fn an_unchanged_expense_has_no_changes() {
    assert_eq!(changes(dinner(), dinner()), NONE);
}

#[test]
fn a_new_amount_is_not_a_change_of_payers_or_shares() {
    let mut after = dinner();
    after.amount = 8000;
    after.base_amount = 8000;
    after.payers[0].amount = 8000;
    for share in &mut after.shares {
        share.amount = 4000;
    }
    assert_eq!(changes(dinner(), after), [ActivityField::Amount]);
}

#[test]
fn a_new_currency_or_rate_changes_the_amount() {
    let mut after = dinner();
    after.currency = "CHF".into();
    after.exchange_rate = Some("1.0712".into());
    assert_eq!(changes(dinner(), after.clone()), [ActivityField::Amount]);
    let mut rate = after.clone();
    rate.exchange_rate = Some("1.05".into());
    assert_eq!(changes(after, rate), [ActivityField::Amount]);
}

#[test]
fn other_payers_or_other_amounts_between_payers_change_the_payers() {
    let mut other = dinner();
    other.payers = vec![SnapshotPayer {
        member: member(2),
        amount: 9000,
    }];
    assert_eq!(changes(dinner(), other), [ActivityField::Payers]);

    let mut two = dinner();
    two.payers = vec![
        SnapshotPayer {
            member: member(1),
            amount: 6000,
        },
        SnapshotPayer {
            member: member(2),
            amount: 3000,
        },
    ];
    let mut moved = two.clone();
    moved.payers[0].amount = 5000;
    moved.payers[1].amount = 4000;
    assert_eq!(changes(two, moved), [ActivityField::Payers]);
}

#[test]
fn participants_methods_and_values_change_the_shares() {
    let mut fewer = dinner();
    fewer.shares.pop();
    assert_eq!(changes(dinner(), fewer), [ActivityField::Shares]);

    let mut weighted = dinner();
    weighted.split_method = SplitMethod::Shares;
    for share in &mut weighted.shares {
        share.value = Some(1);
    }
    assert_eq!(changes(dinner(), weighted.clone()), [ActivityField::Shares]);

    let mut heavier = weighted.clone();
    heavier.shares[0].value = Some(2);
    assert_eq!(changes(weighted, heavier), [ActivityField::Shares]);
}

#[test]
fn every_field_of_an_expense_shows_in_order() {
    let mut after = dinner();
    after.title = "Lunch".into();
    after.category = Some(CategoryId::from(Uuid::from_u128(9)));
    after.spent_on = day(2);
    after.amount = 100;
    after.note = Some("Cash".into());
    assert_eq!(
        changes(dinner(), after),
        [
            ActivityField::Title,
            ActivityField::Category,
            ActivityField::Date,
            ActivityField::Amount,
            ActivityField::Note,
        ]
    );
}

#[test]
fn groups_members_categories_and_payments_compare_their_fields() {
    let group = GroupSnapshot {
        name: "Trip".into(),
        base_currency: "EUR".into(),
        members_can_invite: true,
        members_can_manage_members: true,
        members_can_edit_all_entries: true,
        ai_access: AgentAccess::EditAll,
    };
    let strict = GroupSnapshot {
        name: "Rome".into(),
        members_can_edit_all_entries: false,
        ai_access: AgentAccess::Read,
        ..group.clone()
    };
    assert_eq!(
        Snapshot::Group(strict).changes_from(&Snapshot::Group(group)),
        [
            ActivityField::Name,
            ActivityField::MembersCanEditAllEntries,
            ActivityField::AiAccess
        ]
    );

    let anna = MemberSnapshot {
        name: "Anna".into(),
        role: Role::Member,
        placeholder: true,
    };
    let owner = MemberSnapshot {
        role: Role::Owner,
        ..anna.clone()
    };
    assert_eq!(
        Snapshot::Member(owner).changes_from(&Snapshot::Member(anna)),
        [ActivityField::Role]
    );

    // A user renamed their account; the group's next change is not it.
    let user = MemberSnapshot {
        name: "Anna".into(),
        role: Role::Member,
        placeholder: false,
    };
    let renamed_owner = MemberSnapshot {
        name: "Ann".into(),
        role: Role::Owner,
        ..user.clone()
    };
    assert_eq!(
        Snapshot::Member(renamed_owner).changes_from(&Snapshot::Member(user)),
        [ActivityField::Role]
    );

    let payment = PaymentSnapshot {
        from: member(1),
        to: member(2),
        amount: 3000,
        currency: "EUR".into(),
        exchange_rate: None,
        base_amount: 3000,
        paid_on: day(3),
        note: None,
    };
    let back = PaymentSnapshot {
        from: member(2),
        to: member(1),
        ..payment.clone()
    };
    assert_eq!(
        Snapshot::Payment(back).changes_from(&Snapshot::Payment(payment.clone())),
        [ActivityField::From, ActivityField::To]
    );

    // Different kinds have nothing in common.
    assert_eq!(
        Snapshot::Payment(payment).changes_from(&Snapshot::Category(CategorySnapshot::Custom {
            name: "Fuel".into()
        })),
        NONE
    );
}

fn activity(event: ActivityEvent, before: Option<Snapshot>, after: Snapshot) -> Activity {
    Activity {
        id: 1,
        at: Utc.with_ymd_and_hms(2026, 11, 21, 12, 0, 0).unwrap(),
        actor: Some(member(1)),
        agent: None,
        event,
        object: Uuid::from_u128(42),
        before,
        after,
    }
}

#[test]
fn only_changes_and_joins_list_changed_fields() {
    let mut lunch = dinner();
    lunch.title = "Lunch".into();
    let changed = activity(
        ActivityEvent::Changed,
        Some(Snapshot::Expense(dinner())),
        Snapshot::Expense(lunch.clone()),
    );
    assert_eq!(changed.changes(), [ActivityField::Title]);

    let deleted = activity(
        ActivityEvent::Deleted,
        Some(Snapshot::Expense(dinner())),
        Snapshot::Expense(lunch.clone()),
    );
    assert_eq!(deleted.changes(), NONE);

    let first = activity(ActivityEvent::Changed, None, Snapshot::Expense(lunch));
    assert_eq!(first.changes(), NONE);

    // Taking over a placeholder: the user's name comes from their account,
    // so it is no change of the name; clients name both in the headline.
    let placeholder = MemberSnapshot {
        name: "Ben".into(),
        role: Role::Member,
        placeholder: true,
    };
    let user = MemberSnapshot {
        name: "Benjamin".into(),
        placeholder: false,
        ..placeholder.clone()
    };
    let joined = activity(
        ActivityEvent::Joined,
        Some(Snapshot::Member(placeholder)),
        Snapshot::Member(user),
    );
    assert_eq!(joined.changes(), NONE);
}

#[test]
fn an_activity_names_its_actor_and_everyone_in_its_snapshots() {
    let category = CategoryId::from(Uuid::from_u128(9));
    let mut after = dinner();
    after.category = Some(category);
    after.shares.push(SnapshotShare {
        member: member(3),
        amount: 0,
        value: None,
    });
    let changed = activity(
        ActivityEvent::Changed,
        Some(Snapshot::Expense(dinner())),
        Snapshot::Expense(after),
    );
    let (members, categories) = changed.named();
    for id in [1, 2, 3] {
        assert!(members.contains(&member(id)));
    }
    assert_eq!(categories, [category]);

    let joined = activity(
        ActivityEvent::Joined,
        None,
        Snapshot::Member(MemberSnapshot {
            name: "Ben".into(),
            role: Role::Member,
            placeholder: false,
        }),
    );
    assert!(
        joined
            .named()
            .0
            .contains(&MemberId::from(Uuid::from_u128(42)))
    );
}
