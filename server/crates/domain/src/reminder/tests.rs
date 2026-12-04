use uuid::Uuid;

use super::*;
use crate::currency::Currency;
use crate::member::Role;
use crate::money::Money;
use crate::user::UserId;

fn id(n: u128) -> MemberId {
    MemberId::from_uuid(Uuid::from_u128(n))
}

fn user(n: u128) -> Member {
    Member {
        id: id(n),
        user: Some(UserId::from_uuid(Uuid::from_u128(100 + n))),
        display_name: format!("User {n}"),
        role: Role::Member,
        version: 1,
    }
}

fn placeholder(n: u128) -> Member {
    Member {
        user: None,
        ..user(n)
    }
}

fn pays(from: u128, to: u128, minor: i64) -> Transfer {
    Transfer {
        from: id(from),
        to: id(to),
        amount: Money::new(minor, Currency::from_code("EUR").unwrap()),
    }
}

/// 2 and 3 pay 1, 4 (a placeholder) pays 5.
fn transfers() -> Vec<Transfer> {
    vec![pays(2, 1, 1200), pays(3, 1, 500), pays(4, 5, 300)]
}

fn members() -> Vec<Member> {
    vec![user(1), user(2), user(3), placeholder(4), user(5)]
}

#[test]
fn a_creditor_reminds_someone_who_pays_them() {
    let remind = members_to_remind(id(1), ReminderTarget::One(id(3)), &transfers(), &members());
    assert_eq!(remind, Ok(vec![id(3)]));
}

#[test]
fn nobody_reminds_someone_who_does_not_pay_them() {
    for (sender, target) in [(5, 2), (2, 3), (3, 1)] {
        let remind = members_to_remind(
            id(sender),
            ReminderTarget::One(id(target)),
            &transfers(),
            &members(),
        );
        assert_eq!(
            remind,
            Err(ReminderError::NothingOwed),
            "{sender} → {target}"
        );
    }
}

#[test]
fn placeholders_strangers_and_oneself_cannot_be_reminded() {
    for (sender, target) in [(5, 4), (1, 9), (1, 1)] {
        let remind = members_to_remind(
            id(sender),
            ReminderTarget::One(id(target)),
            &transfers(),
            &members(),
        );
        assert_eq!(
            remind,
            Err(ReminderError::NotRemindable),
            "{sender} → {target}"
        );
    }
}

#[test]
fn asking_everyone_reminds_every_debtor_with_an_account() {
    let remind = members_to_remind(id(5), ReminderTarget::Everyone, &transfers(), &members());
    assert_eq!(remind, Ok(vec![id(2), id(3)]));
}

#[test]
fn asking_everyone_leaves_out_the_sender() {
    let remind = members_to_remind(id(2), ReminderTarget::Everyone, &transfers(), &members());
    assert_eq!(remind, Ok(vec![id(3)]));
}

#[test]
fn removed_members_are_not_reminded() {
    let current: Vec<Member> = members().into_iter().filter(|m| m.id != id(2)).collect();
    let remind = members_to_remind(id(1), ReminderTarget::Everyone, &transfers(), &current);
    assert_eq!(remind, Ok(vec![id(3)]));
}

#[test]
fn a_settled_group_owes_nothing() {
    let remind = members_to_remind(id(1), ReminderTarget::Everyone, &[], &members());
    assert_eq!(remind, Err(ReminderError::NothingOwed));
    let only_placeholders = [pays(4, 5, 300)];
    let remind = members_to_remind(
        id(1),
        ReminderTarget::Everyone,
        &only_placeholders,
        &members(),
    );
    assert_eq!(remind, Err(ReminderError::NothingOwed));
}
