//! Unit tests for the group access policy.

use domain::{
    CategoryId, CategoryKind, CategoryName, Currency, ExpenseDetails, ExpenseId, ExpenseTitle,
    Group, GroupId, GroupPermissions, MemberId, Money, Name, Payers, Payment, Role, Split,
};
use uuid::Uuid;

use super::*;

const OWNER: u128 = 1;
const MEMBER: u128 = 2;
const OTHER_MEMBER: u128 = 3;
const PLACEHOLDER: u128 = 4;
const SECOND_OWNER: u128 = 5;

fn member(n: u128, role: Role, linked: bool) -> Member {
    Member {
        id: MemberId::from_uuid(Uuid::from_u128(100 + n)),
        user: linked.then(|| UserId::from_uuid(Uuid::from_u128(n))),
        display_name: format!("Member {n}"),
        role,
        version: 1,
    }
}

fn group(members_can_manage_members: bool) -> GroupWithMembers {
    GroupWithMembers {
        group: Group {
            id: GroupId::from_uuid(Uuid::from_u128(9)),
            name: Name::parse("Trip").unwrap(),
            base_currency: Currency::from_code("EUR").unwrap(),
            permissions: GroupPermissions {
                members_can_manage_members,
                ..GroupPermissions::default()
            },
            version: 1,
        },
        members: vec![
            member(OWNER, Role::Owner, true),
            member(MEMBER, Role::Member, true),
            member(OTHER_MEMBER, Role::Member, true),
            member(PLACEHOLDER, Role::Member, false),
            member(SECOND_OWNER, Role::Owner, true),
        ],
    }
}

fn access(group: &GroupWithMembers, n: u128) -> GroupAccess<'_> {
    GroupAccess::of(UserId::from_uuid(Uuid::from_u128(n)), group).unwrap()
}

fn target(group: &GroupWithMembers, n: u128) -> &Member {
    group
        .member(MemberId::from_uuid(Uuid::from_u128(100 + n)))
        .unwrap()
}

#[test]
fn strangers_have_no_access() {
    let group = group(true);
    assert!(GroupAccess::of(UserId::from_uuid(Uuid::from_u128(42)), &group).is_none());
    // A placeholder's ID is no user.
    assert!(GroupAccess::of(UserId::from_uuid(Uuid::from_u128(PLACEHOLDER)), &group).is_none());
}

#[test]
fn finds_the_users_own_member() {
    let group = group(true);
    assert_eq!(access(&group, MEMBER).me(), target(&group, MEMBER));
}

#[test]
fn only_owners_change_settings_and_roles() {
    let group = group(true);
    assert!(access(&group, OWNER).can_change_settings());
    assert!(access(&group, OWNER).can_change_roles());
    assert!(!access(&group, MEMBER).can_change_settings());
    assert!(!access(&group, MEMBER).can_change_roles());
}

#[test]
fn members_manage_members_if_the_group_allows_it() {
    for allowed in [true, false] {
        let group = group(allowed);
        let member = access(&group, MEMBER);
        assert_eq!(member.can_add_placeholders(), allowed);
        assert_eq!(member.can_rename_placeholders(), allowed);
        assert_eq!(member.can_remove(target(&group, PLACEHOLDER)), allowed);
        assert_eq!(member.can_remove(target(&group, OTHER_MEMBER)), allowed);

        let owner = access(&group, OWNER);
        assert!(owner.can_add_placeholders());
        assert!(owner.can_rename_placeholders());
        assert!(owner.can_remove(target(&group, MEMBER)));
    }
}

#[test]
fn only_owners_remove_owners() {
    let group = group(true);
    assert!(!access(&group, MEMBER).can_remove(target(&group, OWNER)));
    assert!(access(&group, SECOND_OWNER).can_remove(target(&group, OWNER)));
}

#[test]
fn everyone_may_leave() {
    let group = group(false);
    assert!(access(&group, MEMBER).can_remove(target(&group, MEMBER)));
    assert!(access(&group, OWNER).can_remove(target(&group, OWNER)));
}

fn invite_by(n: Option<u128>) -> Invite {
    Invite {
        id: domain::InviteId::from_uuid(Uuid::from_u128(77)),
        group: GroupId::from_uuid(Uuid::from_u128(9)),
        created_by: n.map(|n| UserId::from_uuid(Uuid::from_u128(n))),
        placeholder: None,
        max_uses: None,
        uses: 0,
        created_at: chrono::DateTime::UNIX_EPOCH,
        expires_at: chrono::DateTime::UNIX_EPOCH,
    }
}

#[test]
fn members_invite_if_the_group_allows_it() {
    for allowed in [true, false] {
        let mut group = group(true);
        group.group.permissions.members_can_invite = allowed;
        assert_eq!(access(&group, MEMBER).can_invite(), allowed);
        assert!(access(&group, OWNER).can_invite());
    }
}

#[test]
fn owners_revoke_every_invite_members_their_own() {
    let group = group(true);
    let by_member = invite_by(Some(MEMBER));
    assert!(access(&group, MEMBER).can_revoke(&by_member));
    assert!(!access(&group, OTHER_MEMBER).can_revoke(&by_member));
    assert!(access(&group, OWNER).can_revoke(&by_member));
    // Nobody owns an invite whose creator deleted their account.
    assert!(!access(&group, MEMBER).can_revoke(&invite_by(None)));
    assert!(access(&group, OWNER).can_revoke(&invite_by(None)));
}

#[test]
fn personal_invites_also_need_managing_members() {
    for (invite, manage) in [(true, true), (true, false), (false, true)] {
        let mut group = group(manage);
        group.group.permissions.members_can_invite = invite;
        assert_eq!(
            access(&group, MEMBER).can_invite_for_placeholders(),
            invite && manage
        );
        assert!(access(&group, OWNER).can_invite_for_placeholders());
    }
}

fn category_by(creator: Option<u128>) -> Category {
    Category {
        id: CategoryId::from_uuid(Uuid::from_u128(50)),
        kind: CategoryKind::Custom {
            name: CategoryName::parse("Fuel").unwrap(),
            icon: None,
        },
        created_by: creator.map(|n| MemberId::from_uuid(Uuid::from_u128(100 + n))),
        version: 1,
    }
}

#[test]
fn members_change_all_categories_if_they_may_edit_all_entries() {
    for allowed in [true, false] {
        let mut group = group(true);
        group.group.permissions.members_can_edit_all_entries = allowed;
        let by_other = category_by(Some(OTHER_MEMBER));
        assert_eq!(
            access(&group, MEMBER).can_change_category(&by_other),
            allowed
        );
        assert!(access(&group, OWNER).can_change_category(&by_other));
        // Their own they may always change.
        assert!(access(&group, MEMBER).can_change_category(&category_by(Some(MEMBER))));
        // Nobody created a category whose creator deleted their account.
        assert_eq!(
            access(&group, MEMBER).can_change_category(&category_by(None)),
            allowed
        );
    }
}

#[test]
fn built_in_categories_belong_to_everyone() {
    let group = group(true);
    let groceries = Category {
        kind: CategoryKind::BuiltIn {
            key: "groceries".to_owned(),
        },
        ..category_by(None)
    };
    assert!(!access(&group, OWNER).can_change_category(&groceries));
    assert!(!access(&group, MEMBER).can_change_category(&groceries));
    // Deleting and restoring them follows the right to edit all entries.
    assert!(access(&group, OWNER).can_change_built_in_categories());
    assert!(access(&group, MEMBER).can_change_built_in_categories());
}

/// 30 € paid by `payer` and recorded by `creator`; the second owner has
/// the only share.
fn expense(payer: u128, creator: Option<u128>) -> Expense {
    let id = |n: u128| MemberId::from_uuid(Uuid::from_u128(100 + n));
    let details = ExpenseDetails {
        title: ExpenseTitle::parse("Fuel").unwrap(),
        category: None,
        spent_on: chrono::NaiveDate::from_ymd_opt(2026, 11, 1).unwrap(),
        amount: Money::new(3_000, Currency::from_code("EUR").unwrap()),
        rate: None,
        payers: Payers::one(
            id(payer),
            Money::new(3_000, Currency::from_code("EUR").unwrap()),
        )
        .unwrap(),
        split: Split::Equal(vec![id(SECOND_OWNER)]),
        note: None,
    };
    Expense {
        id: ExpenseId::from_uuid(Uuid::from_u128(60)),
        amounts: details
            .amounts(Currency::from_code("EUR").unwrap())
            .unwrap(),
        details,
        created_by: creator.map(id),
        version: 1,
        receipts: 0,
    }
}

#[test]
fn members_change_all_expenses_if_they_may_edit_all_entries() {
    for allowed in [true, false] {
        let mut group = group(true);
        group.group.permissions.members_can_edit_all_entries = allowed;
        let others = expense(OTHER_MEMBER, Some(OTHER_MEMBER));
        assert_eq!(access(&group, MEMBER).can_change_expense(&others), allowed);
        assert!(access(&group, OWNER).can_change_expense(&others));
        // Their own are those they recorded or paid.
        assert!(access(&group, MEMBER).can_change_expense(&expense(OTHER_MEMBER, Some(MEMBER))));
        assert!(access(&group, MEMBER).can_change_expense(&expense(MEMBER, Some(OTHER_MEMBER))));
        assert!(access(&group, MEMBER).can_change_expense(&expense(MEMBER, None)));
        // A share alone does not make it theirs.
        let mut shared = expense(OWNER, Some(OWNER));
        shared.details.split =
            Split::Equal(vec![MemberId::from_uuid(Uuid::from_u128(100 + MEMBER))]);
        assert_eq!(access(&group, MEMBER).can_change_expense(&shared), allowed);
        assert_eq!(
            access(&group, MEMBER).can_change_expense(&expense(OTHER_MEMBER, None)),
            allowed
        );
    }
}

fn payment(from: u128, to: u128, creator: Option<u128>) -> Payment {
    let id = |n: u128| MemberId::from_uuid(Uuid::from_u128(100 + n));
    Payment {
        id: domain::PaymentId::from_uuid(Uuid::from_u128(70)),
        details: domain::PaymentDetails {
            from: id(from),
            to: id(to),
            amount: Money::new(3_000, Currency::from_code("EUR").unwrap()),
            rate: None,
            paid_on: chrono::NaiveDate::from_ymd_opt(2026, 11, 2).unwrap(),
            note: None,
        },
        base_amount: Money::new(3_000, Currency::from_code("EUR").unwrap()),
        created_by: creator.map(id),
        version: 1,
    }
}

#[test]
fn members_change_all_payments_if_they_may_edit_all_entries() {
    for allowed in [true, false] {
        let mut group = group(true);
        group.group.permissions.members_can_edit_all_entries = allowed;
        let others = payment(OTHER_MEMBER, OWNER, Some(OWNER));
        assert_eq!(access(&group, MEMBER).can_change_payment(&others), allowed);
        assert!(access(&group, OWNER).can_change_payment(&others));
        // Their own are those they recorded, sent or received.
        let member = access(&group, MEMBER);
        assert!(member.can_change_payment(&payment(OTHER_MEMBER, OWNER, Some(MEMBER))));
        assert!(member.can_change_payment(&payment(MEMBER, OWNER, None)));
        assert!(member.can_change_payment(&payment(OWNER, MEMBER, None)));
    }
}
