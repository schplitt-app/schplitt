//! `PgInviteRepository` against `PostgreSQL`.

use application::ports::{GroupRepository, NewGroup, NewUser, UserRepository};
use chrono::TimeDelta;
use domain::{Currency, GroupPermissions, InviteLifetime, Name, Role};

use super::*;
use crate::postgres::{MIGRATOR, PgGroupRepository, PgUserRepository};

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

/// Alice's group "Trip" with the placeholder Carol.
struct Trip {
    groups: PgGroupRepository,
    invites: PgInviteRepository,
    id: GroupId,
    alice: User,
    carol: MemberId,
}

async fn trip(pool: &PgPool) -> Trip {
    let groups = PgGroupRepository::new(pool.clone());
    let alice = user(pool, "alice", "Alice").await;
    let created = groups
        .create(
            &NewGroup {
                id: None,
                owner_member: None,
                name: Name::parse("Trip").unwrap(),
                base_currency: Currency::from_code("EUR").unwrap(),
                permissions: GroupPermissions::default(),
                categories: Vec::new(),
            },
            &alice,
        )
        .await
        .unwrap();
    let id = created.group.id;
    let carol = groups
        .add_placeholder(id, None, &Name::parse("Carol").unwrap(), alice.id)
        .await
        .unwrap()
        .id;
    Trip {
        groups,
        invites: PgInviteRepository::new(pool.clone()),
        id,
        alice,
        carol,
    }
}

fn for_anyone(max_uses: Option<u32>) -> NewInvite {
    NewInvite::for_anyone(
        InviteLifetime::default(),
        max_uses.map(|max| MaxUses::new(max).unwrap()),
    )
}

impl Trip {
    async fn invite(&self, new: &NewInvite) -> CreatedInvite {
        self.invites
            .create(self.id, new, self.alice.id)
            .await
            .unwrap()
    }

    async fn uses(&self, pool: &PgPool, id: InviteId) -> i32 {
        sqlx::query_scalar("SELECT uses FROM invites WHERE id = $1")
            .bind(id.as_uuid())
            .fetch_one(pool)
            .await
            .unwrap()
    }
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn stores_only_the_hash_of_the_token(pool: PgPool) {
    let trip = trip(&pool).await;
    let created = trip
        .invite(&NewInvite::for_anyone(
            InviteLifetime::from_hours(5).unwrap(),
            Some(MaxUses::new(3).unwrap()),
        ))
        .await;
    let invite = &created.invite;
    assert_eq!(invite.group, trip.id);
    assert_eq!(invite.created_by, Some(trip.alice.id));
    assert_eq!(invite.max_uses, Some(MaxUses::new(3).unwrap()));
    assert_eq!(invite.uses, 0);
    assert_eq!(invite.expires_at - invite.created_at, TimeDelta::hours(5));

    let stored: Vec<u8> = sqlx::query_scalar("SELECT token_hash FROM invites WHERE id = $1")
        .bind(invite.id.as_uuid())
        .fetch_one(&pool)
        .await
        .unwrap();
    assert_eq!(stored, sha256(created.token.as_str()));
    let found = trip
        .invites
        .find_live_by_token(created.token.as_str())
        .await
        .unwrap();
    assert_eq!(found.as_ref(), Some(invite));
    let unknown = trip.invites.find_live_by_token("unknown").await.unwrap();
    assert_eq!(unknown, None);
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn personal_invites_need_a_placeholder_of_the_group(pool: PgPool) {
    let trip = trip(&pool).await;
    let lifetime = InviteLifetime::default();
    let created = trip
        .invite(&NewInvite::for_placeholder(lifetime, trip.carol))
        .await;
    assert_eq!(created.invite.placeholder, Some(trip.carol));
    assert_eq!(created.invite.max_uses, Some(MaxUses::ONCE));

    let alice_member = trip.groups.find(trip.id).await.unwrap().unwrap().members[0].id;
    let result = trip
        .invites
        .create(
            trip.id,
            &NewInvite::for_placeholder(lifetime, alice_member),
            trip.alice.id,
        )
        .await;
    assert!(matches!(result, Err(WriteError::NotFound)));
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn deleted_groups_get_no_invites_and_lose_theirs(pool: PgPool) {
    let trip = trip(&pool).await;
    let created = trip.invite(&for_anyone(None)).await;
    trip.groups.delete(trip.id, 1, trip.alice.id).await.unwrap();
    let found = trip
        .invites
        .find_live_by_token(created.token.as_str())
        .await
        .unwrap();
    assert_eq!(found, None);
    let result = trip
        .invites
        .create(trip.id, &for_anyone(None), trip.alice.id)
        .await;
    assert!(matches!(result, Err(WriteError::NotFound)));
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn lists_live_invites_only(pool: PgPool) {
    let trip = trip(&pool).await;
    let live = trip.invite(&for_anyone(None)).await.invite;
    let revoked = trip.invite(&for_anyone(None)).await.invite;
    trip.invites
        .revoke(trip.id, revoked.id, trip.alice.id)
        .await
        .unwrap();
    let expired = trip.invite(&for_anyone(None)).await.invite;
    sqlx::query(
        "UPDATE invites SET created_at = now() - interval '2 days',
                            expires_at = now() - interval '1 day'
         WHERE id = $1",
    )
    .bind(expired.id.as_uuid())
    .execute(&pool)
    .await
    .unwrap();
    let used_up = trip.invite(&for_anyone(Some(1))).await.invite;
    sqlx::query("UPDATE invites SET uses = 1 WHERE id = $1")
        .bind(used_up.id.as_uuid())
        .execute(&pool)
        .await
        .unwrap();

    assert_eq!(trip.invites.list_live(trip.id).await.unwrap(), [live]);
    // Expired invites can still be revoked; revoked ones are gone.
    assert!(
        trip.invites
            .find(trip.id, expired.id)
            .await
            .unwrap()
            .is_some()
    );
    assert_eq!(trip.invites.find(trip.id, revoked.id).await.unwrap(), None);
    let again = trip
        .invites
        .revoke(trip.id, revoked.id, trip.alice.id)
        .await;
    assert!(matches!(again, Err(WriteError::NotFound)));
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn deletes_invites_that_are_no_longer_live(pool: PgPool) {
    let trip = trip(&pool).await;
    let live = trip.invite(&for_anyone(None)).await.invite;
    let revoked = trip.invite(&for_anyone(None)).await.invite;
    trip.invites
        .revoke(trip.id, revoked.id, trip.alice.id)
        .await
        .unwrap();
    let expired = trip.invite(&for_anyone(None)).await.invite;
    sqlx::query(
        "UPDATE invites SET created_at = now() - interval '2 days',
                            expires_at = now() - interval '1 day'
         WHERE id = $1",
    )
    .bind(expired.id.as_uuid())
    .execute(&pool)
    .await
    .unwrap();
    let used_up = trip.invite(&for_anyone(Some(1))).await.invite;
    sqlx::query("UPDATE invites SET uses = 1 WHERE id = $1")
        .bind(used_up.id.as_uuid())
        .execute(&pool)
        .await
        .unwrap();

    assert_eq!(trip.invites.delete_dead().await.unwrap(), 3);
    let left: Vec<Uuid> = sqlx::query_scalar("SELECT id FROM invites")
        .fetch_all(&pool)
        .await
        .unwrap();
    assert_eq!(left, [live.id.as_uuid()]);
    assert_eq!(trip.invites.delete_dead().await.unwrap(), 0);
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn deletes_the_invites_of_deleted_groups(pool: PgPool) {
    let trip = trip(&pool).await;
    trip.invite(&for_anyone(None)).await;
    sqlx::query("UPDATE groups SET deleted_at = now() WHERE id = $1")
        .bind(trip.id.as_uuid())
        .execute(&pool)
        .await
        .unwrap();

    assert_eq!(trip.invites.delete_dead().await.unwrap(), 1);
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn joining_adds_a_member_and_counts_a_use(pool: PgPool) {
    let trip = trip(&pool).await;
    let invite = trip.invite(&for_anyone(None)).await.invite;
    let bob = user(&pool, "bob", "Bob").await;

    let joined = trip.invites.join(&invite, &bob).await.unwrap();
    assert!(joined.joined);
    assert_eq!(joined.group, trip.id);
    let group = trip.groups.find(trip.id).await.unwrap().unwrap();
    let member = group.member_of_user(bob.id).unwrap();
    assert_eq!(member.id, joined.member);
    assert_eq!(member.role, Role::Member);
    assert_eq!(member.display_name, "Bob");
    assert_eq!(trip.uses(&pool, invite.id).await, 1);

    // Again: the same member, no use counted.
    let again = trip.invites.join(&invite, &bob).await.unwrap();
    assert_eq!(
        again,
        Membership {
            joined: false,
            ..joined
        }
    );
    assert_eq!(trip.uses(&pool, invite.id).await, 1);
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn members_who_left_come_back_as_members(pool: PgPool) {
    let trip = trip(&pool).await;
    let invite = trip.invite(&for_anyone(None)).await.invite;
    let bob = user(&pool, "bob", "Bob").await;
    let first = trip.invites.join(&invite, &bob).await.unwrap();
    let group = trip.groups.find(trip.id).await.unwrap().unwrap();
    let owner = trip
        .groups
        .update_member(
            trip.id,
            &domain::Member {
                role: Role::Owner,
                ..group.member(first.member).unwrap().clone()
            },
            trip.alice.id,
        )
        .await
        .unwrap();
    trip.groups
        .remove_member(trip.id, owner.id, owner.version, bob.id)
        .await
        .unwrap();

    let back = trip.invites.join(&invite, &bob).await.unwrap();
    assert!(back.joined);
    assert_eq!(back.member, first.member);
    let group = trip.groups.find(trip.id).await.unwrap().unwrap();
    assert_eq!(group.member(back.member).unwrap().role, Role::Member);
    assert_eq!(trip.uses(&pool, invite.id).await, 2);
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn personal_invites_link_the_user_to_the_placeholder(pool: PgPool) {
    let trip = trip(&pool).await;
    let invite = trip
        .invite(&NewInvite::for_placeholder(
            InviteLifetime::default(),
            trip.carol,
        ))
        .await
        .invite;
    let carol = user(&pool, "carol", "Carol Smith").await;

    let joined = trip.invites.join(&invite, &carol).await.unwrap();
    assert_eq!(joined.member, trip.carol);
    let group = trip.groups.find(trip.id).await.unwrap().unwrap();
    let member = group.member(trip.carol).unwrap();
    assert_eq!(member.user, Some(carol.id));
    assert_eq!(member.display_name, "Carol Smith");

    // Used once.
    let dave = user(&pool, "dave", "Dave").await;
    let result = trip.invites.join(&invite, &dave).await;
    assert!(matches!(result, Err(JoinError::Unusable)));
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn members_cannot_take_over_a_placeholder(pool: PgPool) {
    let trip = trip(&pool).await;
    let invite = trip
        .invite(&NewInvite::for_placeholder(
            InviteLifetime::default(),
            trip.carol,
        ))
        .await
        .invite;
    let result = trip.invites.join(&invite, &trip.alice).await;
    assert!(matches!(result, Err(JoinError::AlreadyMember)));
    assert_eq!(trip.uses(&pool, invite.id).await, 0);
    let group = trip.groups.find(trip.id).await.unwrap().unwrap();
    assert!(group.member(trip.carol).unwrap().is_placeholder());
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn the_last_use_goes_to_one_user_only(pool: PgPool) {
    let trip = trip(&pool).await;
    let invite = trip.invite(&for_anyone(Some(1))).await.invite;
    let bob = user(&pool, "bob", "Bob").await;
    let dave = user(&pool, "dave", "Dave").await;

    let (for_bob, for_dave) = tokio::join!(
        trip.invites.join(&invite, &bob),
        trip.invites.join(&invite, &dave),
    );
    let joined = [for_bob.is_ok(), for_dave.is_ok()];
    assert_eq!(joined.iter().filter(|ok| **ok).count(), 1, "{joined:?}");
    for result in [for_bob, for_dave] {
        assert!(matches!(result, Ok(_) | Err(JoinError::Unusable)));
    }
    assert_eq!(trip.uses(&pool, invite.id).await, 1);
    let members = trip.groups.find(trip.id).await.unwrap().unwrap().members;
    assert_eq!(members.len(), 3);
}

/// Bob as a member of the trip, with an invite he created.
async fn bobs_invite(pool: &PgPool, trip: &Trip) -> (domain::Member, Invite) {
    let invite = trip.invite(&for_anyone(None)).await.invite;
    let bob = user(pool, "bob", "Bob").await;
    let joined = trip.invites.join(&invite, &bob).await.unwrap();
    let member = trip
        .groups
        .find(trip.id)
        .await
        .unwrap()
        .unwrap()
        .member(joined.member)
        .unwrap()
        .clone();
    let his = trip
        .invites
        .create(trip.id, &for_anyone(None), bob.id)
        .await
        .unwrap();
    (member, his.invite)
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn removing_a_member_revokes_their_invites(pool: PgPool) {
    let trip = trip(&pool).await;
    let (bob, his) = bobs_invite(&pool, &trip).await;
    let alices = trip.invite(&for_anyone(None)).await.invite;
    trip.groups
        .remove_member(trip.id, bob.id, bob.version, trip.alice.id)
        .await
        .unwrap();
    assert_eq!(trip.invites.find(trip.id, his.id).await.unwrap(), None);
    assert!(
        trip.invites
            .find(trip.id, alices.id)
            .await
            .unwrap()
            .is_some()
    );
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn invites_of_members_are_revoked_when_they_may_no_longer_invite(pool: PgPool) {
    let trip = trip(&pool).await;
    let (_, his) = bobs_invite(&pool, &trip).await;
    let alices = trip.invite(&for_anyone(None)).await.invite;
    let group = trip.groups.find(trip.id).await.unwrap().unwrap().group;
    let strict = trip
        .groups
        .update(
            &domain::Group {
                permissions: GroupPermissions {
                    members_can_invite: false,
                    ..group.permissions
                },
                ..group
            },
            trip.alice.id,
        )
        .await
        .unwrap();
    assert_eq!(trip.invites.find(trip.id, his.id).await.unwrap(), None);
    assert!(
        trip.invites
            .find(trip.id, alices.id)
            .await
            .unwrap()
            .is_some()
    );

    // Allowing it again does not bring them back.
    trip.groups
        .update(
            &domain::Group {
                permissions: GroupPermissions::default(),
                ..strict
            },
            trip.alice.id,
        )
        .await
        .unwrap();
    assert_eq!(trip.invites.find(trip.id, his.id).await.unwrap(), None);
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn demoted_owners_lose_their_invites_if_members_may_not_invite(pool: PgPool) {
    let trip = trip(&pool).await;
    let (bob, _) = bobs_invite(&pool, &trip).await;
    let owner = trip
        .groups
        .update_member(
            trip.id,
            &domain::Member {
                role: Role::Owner,
                ..bob
            },
            trip.alice.id,
        )
        .await
        .unwrap();
    let group = trip.groups.find(trip.id).await.unwrap().unwrap().group;
    trip.groups
        .update(
            &domain::Group {
                permissions: GroupPermissions {
                    members_can_invite: false,
                    ..group.permissions
                },
                ..group
            },
            trip.alice.id,
        )
        .await
        .unwrap();
    // Bob is an owner: his invite survives the stricter group.
    let bob_user = owner.user.unwrap();
    let as_owner = trip
        .invites
        .create(trip.id, &for_anyone(None), bob_user)
        .await
        .unwrap()
        .invite;
    assert!(
        trip.invites
            .find(trip.id, as_owner.id)
            .await
            .unwrap()
            .is_some()
    );

    trip.groups
        .update_member(
            trip.id,
            &domain::Member {
                role: Role::Member,
                ..owner
            },
            trip.alice.id,
        )
        .await
        .unwrap();
    assert_eq!(trip.invites.find(trip.id, as_owner.id).await.unwrap(), None);
}

#[sqlx::test(migrator = "MIGRATOR")]
async fn personal_invites_of_members_are_revoked_when_they_may_no_longer_manage(pool: PgPool) {
    let trip = trip(&pool).await;
    let (bob, general) = bobs_invite(&pool, &trip).await;
    let personal = trip
        .invites
        .create(
            trip.id,
            &NewInvite::for_placeholder(InviteLifetime::default(), trip.carol),
            bob.user.unwrap(),
        )
        .await
        .unwrap()
        .invite;
    let group = trip.groups.find(trip.id).await.unwrap().unwrap().group;
    trip.groups
        .update(
            &domain::Group {
                permissions: GroupPermissions {
                    members_can_manage_members: false,
                    ..group.permissions
                },
                ..group
            },
            trip.alice.id,
        )
        .await
        .unwrap();
    assert_eq!(trip.invites.find(trip.id, personal.id).await.unwrap(), None);
    assert!(
        trip.invites
            .find(trip.id, general.id)
            .await
            .unwrap()
            .is_some()
    );
}
