//! `PgGroupRepository` against `PostgreSQL`.

use application::ports::{NewUser, UserRepository};

use super::*;
use crate::postgres::{MIGRATOR, PgUserRepository};

async fn user(pool: &PgPool, subject: &str, name: &str) -> User {
    PgUserRepository::new(pool.clone())
        .upsert_by_identity(&NewUser {
            issuer: "https://auth.example".to_owned(),
            subject: subject.to_owned(),
            display_name: name.to_owned(),
            email: None,
            locale: "en".to_owned(),
            approved: true,
        })
        .await
        .unwrap()
        .unwrap()
        .user
}

fn named(name: &str) -> NewGroup {
    NewGroup {
        id: None,
        owner_member: None,
        name: Name::parse(name).unwrap(),
        base_currency: Currency::from_code("EUR").unwrap(),
        permissions: GroupPermissions::default(),
        categories: Vec::new(),
    }
}

/// Alice's group "Trip" with Bob as a member.
async fn trip(pool: &PgPool) -> (PgGroupRepository, GroupWithMembers, User, Member) {
    let groups = PgGroupRepository::new(pool.clone());
    let alice = user(pool, "alice", "Alice").await;
    let bob = user(pool, "bob", "Bob").await;
    let trip = groups.create(&named("Trip"), &alice).await.unwrap();
    let bob_id: Uuid = sqlx::query_scalar(
        "INSERT INTO group_members (group_id, user_id) VALUES ($1, $2) RETURNING id",
    )
    .bind(trip.group.id.as_uuid())
    .bind(bob.id.as_uuid())
    .fetch_one(pool)
    .await
    .unwrap();
    let trip = groups.find(trip.group.id).await.unwrap().unwrap();
    let bob_member = trip.member(MemberId::from_uuid(bob_id)).unwrap().clone();
    (groups, trip, alice, bob_member)
}

fn alice_member(trip: &GroupWithMembers, alice: &User) -> Member {
    trip.member_of_user(alice.id).unwrap().clone()
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn creates_a_group_under_chosen_ids_once(pool: PgPool) {
    let groups = PgGroupRepository::new(pool.clone());
    let alice = user(&pool, "alice", "Alice").await;
    let chosen = NewGroup {
        id: Some(GroupId::from_uuid(Uuid::from_u128(
            0x0190_a000_0000_7000_8000_0000_0000_0100,
        ))),
        owner_member: Some(MemberId::from_uuid(Uuid::from_u128(
            0x0190_a000_0000_7000_8000_0000_0000_0001,
        ))),
        ..named("Trip")
    };
    let created = groups.create(&chosen, &alice).await.unwrap();
    assert_eq!(Some(created.group.id), chosen.id);
    assert_eq!(
        created.member_of_user(alice.id).map(|member| member.id),
        chosen.owner_member
    );

    let again = groups.create(&chosen, &alice).await;
    assert!(matches!(again, Err(WriteError::IdTaken)), "{again:?}");
    let member_taken = NewGroup {
        id: Some(GroupId::from_uuid(Uuid::from_u128(
            0x0190_a000_0000_7000_8000_0000_0000_0200,
        ))),
        ..chosen.clone()
    };
    let result = groups.create(&member_taken, &alice).await;
    assert!(matches!(result, Err(WriteError::IdTaken)), "{result:?}");
    // Neither left a group behind.
    let count: i64 = sqlx::query_scalar("SELECT count(*) FROM groups")
        .fetch_one(&pool)
        .await
        .unwrap();
    assert_eq!(count, 1);
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn creates_a_group_with_its_creator_as_owner(pool: PgPool) {
    let groups = PgGroupRepository::new(pool.clone());
    let alice = user(&pool, "alice", "Alice").await;
    let strict = GroupPermissions {
        members_can_invite: false,
        members_can_manage_members: true,
        members_can_edit_all_entries: false,
        ai_access: domain::AgentAccess::EditAll,
    };
    let created = groups
        .create(
            &NewGroup {
                id: None,
                owner_member: None,
                permissions: strict,
                ..named("Trip")
            },
            &alice,
        )
        .await
        .unwrap();
    assert_eq!(created.group.name.as_str(), "Trip");
    assert_eq!(created.group.base_currency.code(), "EUR");
    assert_eq!(created.group.permissions, strict);
    assert_eq!(created.group.version, 1);
    let [owner] = created.members.as_slice() else {
        panic!("expected one member, got {:?}", created.members);
    };
    assert_eq!(owner.user, Some(alice.id));
    assert_eq!(owner.display_name, "Alice");
    assert_eq!(owner.role, Role::Owner);
    assert_eq!(groups.find(created.group.id).await.unwrap(), Some(created));
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn lists_only_current_memberships_by_name(pool: PgPool) {
    let (groups, trip, alice, bob) = trip(&pool).await;
    let carol = user(&pool, "carol", "Carol").await;
    groups.create(&named("Carol's"), &carol).await.unwrap();
    let flat = groups
        .create(&named("Flat"), &bob_user(&pool).await)
        .await
        .unwrap();
    groups.create(&named("Attic"), &alice).await.unwrap();

    let names = |list: Vec<GroupSummary>| {
        list.into_iter()
            .map(|summary| (summary.group.name.into_string(), summary.role))
            .collect::<Vec<_>>()
    };
    assert_eq!(
        names(groups.list_for_user(alice.id).await.unwrap()),
        [
            ("Attic".to_owned(), Role::Owner),
            ("Trip".to_owned(), Role::Owner)
        ]
    );
    let bob_id = bob.user.unwrap();
    assert_eq!(
        names(groups.list_for_user(bob_id).await.unwrap()),
        [
            ("Flat".to_owned(), Role::Owner),
            ("Trip".to_owned(), Role::Member)
        ]
    );

    groups
        .remove_member(trip.group.id, bob.id, bob.version, alice.id)
        .await
        .unwrap();
    groups.delete(flat.group.id, 1, bob_id).await.unwrap();
    assert_eq!(names(groups.list_for_user(bob_id).await.unwrap()), []);
}

async fn bob_user(pool: &PgPool) -> User {
    user(pool, "bob", "Bob").await
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn updates_with_the_current_version_only(pool: PgPool) {
    let (groups, trip, alice, _) = trip(&pool).await;
    let changed = Group {
        name: Name::parse("Rome").unwrap(),
        base_currency: Currency::from_code("CHF").unwrap(),
        permissions: GroupPermissions {
            members_can_invite: false,
            ..GroupPermissions::default()
        },
        ..trip.group.clone()
    };
    let updated = groups.update(&changed, alice.id).await.unwrap();
    assert_eq!(
        updated,
        Group {
            version: 2,
            ..changed.clone()
        }
    );
    assert_eq!(
        groups.find(trip.group.id).await.unwrap().unwrap().group,
        updated
    );

    let outdated = groups.update(&changed, alice.id).await;
    assert!(matches!(outdated, Err(WriteError::VersionConflict)));
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn keeps_the_base_currency_once_there_are_entries(pool: PgPool) {
    let (groups, trip, alice, _) = trip(&pool).await;
    let expense: Uuid = sqlx::query_scalar(
        "INSERT INTO expenses (group_id, title, spent_on, amount, currency, base_amount,
                               split_method)
         VALUES ($1, 'Dinner', '2026-10-31', 9000, 'EUR', 9000, 'equal')
         RETURNING id",
    )
    .bind(trip.group.id.as_uuid())
    .fetch_one(&pool)
    .await
    .unwrap();
    let to_chf = Group {
        base_currency: Currency::from_code("CHF").unwrap(),
        ..trip.group.clone()
    };
    let result = groups.update(&to_chf, alice.id).await;
    assert!(matches!(result, Err(WriteError::HasEntries)));

    let renamed = Group {
        name: Name::parse("Rome").unwrap(),
        ..trip.group.clone()
    };
    let renamed = groups.update(&renamed, alice.id).await.unwrap();

    // Deleted expenses no longer count.
    sqlx::query("UPDATE expenses SET deleted_at = now() WHERE id = $1")
        .bind(expense)
        .execute(&pool)
        .await
        .unwrap();
    let to_chf = Group {
        base_currency: Currency::from_code("CHF").unwrap(),
        ..renamed
    };
    assert!(groups.update(&to_chf, alice.id).await.is_ok());
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn deleted_groups_are_gone(pool: PgPool) {
    let (groups, trip, alice, _) = trip(&pool).await;
    let outdated = groups.delete(trip.group.id, 7, alice.id).await;
    assert!(matches!(outdated, Err(WriteError::VersionConflict)));
    groups.delete(trip.group.id, 1, alice.id).await.unwrap();
    assert_eq!(groups.find(trip.group.id).await.unwrap(), None);
    let again = groups.delete(trip.group.id, 2, alice.id).await;
    assert!(matches!(again, Err(WriteError::NotFound)));
    let update = groups.update(&trip.group, alice.id).await;
    assert!(matches!(update, Err(WriteError::NotFound)));
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn renames_placeholders_but_not_users(pool: PgPool) {
    let (groups, trip, alice, bob) = trip(&pool).await;
    let carol = groups
        .add_placeholder(
            trip.group.id,
            None,
            &Name::parse("Carol").unwrap(),
            alice.id,
        )
        .await
        .unwrap();
    assert_eq!(carol.display_name, "Carol");
    assert_eq!(carol.user, None);
    assert_eq!(carol.role, Role::Member);

    let renamed = Member {
        display_name: "Caroline".to_owned(),
        ..carol
    };
    let stored = groups
        .update_member(trip.group.id, &renamed, alice.id)
        .await
        .unwrap();
    assert_eq!(
        stored,
        Member {
            version: 2,
            ..renamed
        }
    );

    let robert = Member {
        display_name: "Robert".to_owned(),
        role: Role::Owner,
        ..bob
    };
    let stored = groups
        .update_member(trip.group.id, &robert, alice.id)
        .await
        .unwrap();
    assert_eq!(stored.display_name, "Bob");
    assert_eq!(stored.role, Role::Owner);
    assert_eq!(stored.version, 2);
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn reports_the_last_owner(pool: PgPool) {
    let (groups, trip, alice, _) = trip(&pool).await;
    let owner = alice_member(&trip, &alice);
    let demoted = Member {
        role: Role::Member,
        ..owner.clone()
    };
    let result = groups
        .update_member(trip.group.id, &demoted, alice.id)
        .await;
    assert!(matches!(result, Err(WriteError::LastOwner)));
    let result = groups
        .remove_member(trip.group.id, owner.id, owner.version, alice.id)
        .await;
    assert!(matches!(result, Err(WriteError::LastOwner)));
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn removed_members_disappear_as_ordinary_members(pool: PgPool) {
    let (groups, trip, alice, bob) = trip(&pool).await;
    let bob = groups
        .update_member(
            trip.group.id,
            &Member {
                role: Role::Owner,
                ..bob
            },
            alice.id,
        )
        .await
        .unwrap();
    let outdated = groups
        .remove_member(trip.group.id, bob.id, 1, alice.id)
        .await;
    assert!(matches!(outdated, Err(WriteError::VersionConflict)));
    groups
        .remove_member(trip.group.id, bob.id, bob.version, alice.id)
        .await
        .unwrap();

    let current = groups.find(trip.group.id).await.unwrap().unwrap();
    assert_eq!(current.members.len(), 1);
    let role: String = sqlx::query_scalar("SELECT role FROM group_members WHERE id = $1")
        .bind(bob.id.as_uuid())
        .fetch_one(&pool)
        .await
        .unwrap();
    assert_eq!(role, "member");

    let again = groups
        .remove_member(trip.group.id, bob.id, bob.version + 1, alice.id)
        .await;
    assert!(matches!(again, Err(WriteError::NotFound)));
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn members_of_other_groups_are_not_found(pool: PgPool) {
    let (groups, trip, alice, _) = trip(&pool).await;
    let flat = groups.create(&named("Flat"), &alice).await.unwrap();
    let dave = groups
        .add_placeholder(flat.group.id, None, &Name::parse("Dave").unwrap(), alice.id)
        .await
        .unwrap();
    let result = groups.update_member(trip.group.id, &dave, alice.id).await;
    assert!(matches!(result, Err(WriteError::NotFound)));
    let result = groups
        .remove_member(trip.group.id, dave.id, dave.version, alice.id)
        .await;
    assert!(matches!(result, Err(WriteError::NotFound)));
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn placeholders_keep_the_id_a_client_chose_once(pool: PgPool) {
    let (groups, trip, alice, _) = trip(&pool).await;
    let id = MemberId::from_uuid(Uuid::from_u128(0x0190_0000_0000_7000_8000_0000_0000_0001));
    let dave = Name::parse("Dave").unwrap();
    let added = groups
        .add_placeholder(trip.group.id, Some(id), &dave, alice.id)
        .await
        .unwrap();
    assert_eq!(added.id, id);
    let again = groups
        .add_placeholder(trip.group.id, Some(id), &dave, alice.id)
        .await;
    assert!(matches!(again, Err(WriteError::IdTaken)));
}
