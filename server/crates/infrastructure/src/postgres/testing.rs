//! Helpers for the adapter tests against `PostgreSQL`.

use application::ports::{GroupRepository, NewGroup, NewUser, UserRepository};
use domain::{Currency, GroupId, GroupPermissions, MemberId, Name, User};
use sqlx::PgPool;

use super::{PgGroupRepository, PgUserRepository};

pub fn eur() -> Currency {
    Currency::from_code("EUR").unwrap()
}

pub async fn user(pool: &PgPool, subject: &str, name: &str) -> User {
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

/// Alice's group "Trip" in euros, with the placeholders Bob and Carol.
pub struct Trip {
    pub groups: PgGroupRepository,
    pub id: GroupId,
    pub alice: User,
    pub alice_member: MemberId,
    pub bob: MemberId,
    pub carol: MemberId,
}

pub async fn trip(pool: &PgPool) -> Trip {
    let groups = PgGroupRepository::new(pool.clone());
    let alice = user(pool, "alice", "Alice").await;
    let created = groups
        .create(
            &NewGroup {
                id: None,
                owner_member: None,
                name: Name::parse("Trip").unwrap(),
                base_currency: eur(),
                permissions: GroupPermissions::default(),
            },
            &alice,
        )
        .await
        .unwrap();
    let id = created.group.id;
    let mut placeholders = Vec::new();
    for name in ["Bob", "Carol"] {
        let member = groups
            .add_placeholder(id, None, &Name::parse(name).unwrap(), alice.id)
            .await
            .unwrap();
        placeholders.push(member.id);
    }
    Trip {
        groups,
        id,
        alice_member: created.members[0].id,
        alice,
        bob: placeholders[0],
        carol: placeholders[1],
    }
}
