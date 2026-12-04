use uuid::Uuid;

use super::*;

#[test]
fn lifetime_lasts_one_hour_to_thirty_days() {
    assert_eq!(
        InviteLifetime::from_hours(0),
        Err(InviteLimitError::Lifetime)
    );
    assert_eq!(InviteLifetime::from_hours(1).unwrap().hours(), 1);
    assert_eq!(InviteLifetime::from_hours(720).unwrap().hours(), 720);
    assert_eq!(
        InviteLifetime::from_hours(721),
        Err(InviteLimitError::Lifetime)
    );
    assert_eq!(
        InviteLifetime::from_hours(u32::MAX),
        Err(InviteLimitError::Lifetime)
    );
}

#[test]
fn lifetime_defaults_to_one_week() {
    assert_eq!(InviteLifetime::default().hours(), 168);
}

#[test]
fn max_uses_is_one_to_a_thousand() {
    assert_eq!(MaxUses::new(0), Err(InviteLimitError::MaxUses));
    assert_eq!(MaxUses::new(1).unwrap().get(), 1);
    assert_eq!(MaxUses::new(1000).unwrap().get(), 1000);
    assert_eq!(MaxUses::new(1001), Err(InviteLimitError::MaxUses));
}

#[test]
fn invites_for_anyone_keep_their_limit() {
    let lifetime = InviteLifetime::from_hours(24).unwrap();
    let limited = NewInvite::for_anyone(lifetime, Some(MaxUses::new(5).unwrap()));
    assert_eq!(limited.lifetime(), lifetime);
    assert_eq!(limited.max_uses(), Some(MaxUses::new(5).unwrap()));
    assert_eq!(limited.placeholder(), None);
    assert_eq!(NewInvite::for_anyone(lifetime, None).max_uses(), None);
}

#[test]
fn personal_invites_can_be_used_once() {
    let carol = MemberId::from_uuid(Uuid::from_u128(3));
    let invite = NewInvite::for_placeholder(InviteLifetime::default(), carol);
    assert_eq!(invite.placeholder(), Some(carol));
    assert_eq!(invite.max_uses(), Some(MaxUses::ONCE));
}
