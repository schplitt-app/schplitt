use super::*;

fn per_minute(servers: u32, anonymous: u32) -> PerMinute {
    PerMinute {
        servers: NonZeroU32::new(servers).unwrap(),
        anonymous: NonZeroU32::new(anonymous).unwrap(),
    }
}

fn allowed(limits: &SenderLimits, sender: &Sender, attempts: usize) -> usize {
    (0..attempts).filter(|_| limits.allow(sender)).count()
}

#[test]
fn bursts_reach_twice_the_rate_per_sender() {
    let limits = SenderLimits::new(per_minute(5, 2));
    let home = Sender::Server("home".to_owned());
    let other = Sender::Server("other".to_owned());
    let stranger = Sender::Anonymous("203.0.113.7".parse().unwrap());

    assert_eq!(allowed(&limits, &home, 20), 10);
    assert_eq!(allowed(&limits, &other, 20), 10);
    assert_eq!(allowed(&limits, &stranger, 20), 4);
}

#[test]
fn the_defaults_are_300_and_30() {
    let limits = SenderLimits::new(PerMinute::default());
    let home = Sender::Server("home".to_owned());
    let stranger = Sender::Anonymous("203.0.113.7".parse().unwrap());
    assert_eq!(allowed(&limits, &home, 1000), 600);
    assert_eq!(allowed(&limits, &stranger, 100), 60);
    limits.forget_idle();
}
