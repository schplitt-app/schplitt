//! Unit and property tests for balances and settlement transfers.

use proptest::prelude::*;
use uuid::Uuid;

use std::cmp::Reverse;

use super::*;
use crate::split::Split;

fn member(n: u128) -> MemberId {
    MemberId::from(Uuid::from_u128(n))
}

fn eur_currency() -> Currency {
    Currency::from_code("EUR").unwrap()
}

fn eur(minor: i64) -> Money {
    Money::new(minor, eur_currency())
}

fn balances_with_equal_expense(payer: u128, total: i64, members: &[u128]) -> Balances {
    let mut balances = Balances::new(eur_currency());
    let split = Split::Equal(members.iter().copied().map(member).collect());
    balances
        .record_expense(&[paid(payer, total)], &split.apply(eur(total)).unwrap())
        .unwrap();
    balances
}

fn paid(n: u128, minor: i64) -> Share {
    Share {
        member: member(n),
        amount: eur(minor),
    }
}

#[test]
fn expense_credits_the_payer_and_debits_the_participants() {
    let balances = balances_with_equal_expense(1, 9_000, &[1, 2, 3]);
    assert_eq!(balances.of(member(1)), eur(6_000));
    assert_eq!(balances.of(member(2)), eur(-3_000));
    assert_eq!(balances.of(member(3)), eur(-3_000));
    assert_eq!(balances.of(member(4)), eur(0));
}

#[test]
fn expense_credits_every_payer_with_what_they_paid() {
    // Anna pays 60, Ben 30 of 90, split equally among the three.
    let mut balances = Balances::new(eur_currency());
    let shares = Split::Equal(vec![member(1), member(2), member(3)])
        .apply(eur(9_000))
        .unwrap();
    balances
        .record_expense(&[paid(1, 6_000), paid(2, 3_000)], &shares)
        .unwrap();
    assert_eq!(balances.of(member(1)), eur(3_000));
    assert_eq!(balances.of(member(2)), eur(0));
    assert_eq!(balances.of(member(3)), eur(-3_000));
}

#[test]
fn settles_with_transfers_to_the_creditor() {
    let balances = balances_with_equal_expense(1, 9_000, &[1, 2, 3]);
    assert_eq!(
        balances.transfers(),
        [
            Transfer {
                from: member(2),
                to: member(1),
                amount: eur(3_000)
            },
            Transfer {
                from: member(3),
                to: member(1),
                amount: eur(3_000)
            },
        ]
    );
}

#[test]
fn payments_reduce_the_debt() {
    let mut balances = balances_with_equal_expense(1, 9_000, &[1, 2, 3]);
    balances
        .record_payment(member(2), member(1), eur(3_000))
        .unwrap();
    assert_eq!(balances.of(member(2)), eur(0));
    assert_eq!(balances.of(member(1)), eur(3_000));
    assert_eq!(balances.transfers().len(), 1);
}

#[test]
fn rejects_invalid_payments_without_changing_balances() {
    let mut balances = balances_with_equal_expense(1, 9_000, &[1, 2]);
    let before = balances.clone();
    let usd = Money::new(100, Currency::from_code("USD").unwrap());

    assert_eq!(
        balances.record_payment(member(1), member(1), eur(100)),
        Err(BalanceError::SelfPayment)
    );
    assert_eq!(
        balances.record_payment(member(2), member(1), eur(0)),
        Err(BalanceError::NonPositivePayment)
    );
    assert!(matches!(
        balances.record_payment(member(2), member(1), usd),
        Err(BalanceError::Money(MoneyError::CurrencyMismatch { .. }))
    ));
    assert_eq!(
        balances.record_payment(member(1), member(2), eur(i64::MAX)),
        Err(BalanceError::Money(MoneyError::Overflow))
    );
    assert_eq!(balances, before);
}

#[test]
fn rejects_shares_in_another_currency() {
    let mut balances = Balances::new(eur_currency());
    let usd = Money::new(100, Currency::from_code("USD").unwrap());
    let shares = [Share {
        member: member(2),
        amount: usd,
    }];
    assert!(balances.record_expense(&[paid(1, 100)], &shares).is_err());
    assert_eq!(balances.iter().count(), 0);
}

#[test]
fn validates_expense_shares_without_changing_balances() {
    let mut balances = balances_with_equal_expense(1, 9_000, &[1, 2]);
    let before = balances.clone();
    let share = |n, minor| Share {
        member: member(n),
        amount: eur(minor),
    };

    assert_eq!(
        balances.record_expense(&[paid(1, 100)], &[]),
        Err(BalanceError::Shares(SplitError::NoParticipants))
    );
    assert_eq!(
        balances.record_expense(&[], &[share(2, 100)]),
        Err(BalanceError::Shares(SplitError::NoParticipants))
    );
    assert_eq!(
        balances.record_expense(&[paid(1, -100)], &[share(2, -100)]),
        Err(BalanceError::Shares(SplitError::NegativeShare(member(1))))
    );
    assert_eq!(
        balances.record_expense(&[paid(1, 200)], &[share(2, 100), share(2, 100)]),
        Err(BalanceError::Shares(SplitError::DuplicateMember(member(2))))
    );
    assert_eq!(
        balances.record_expense(&[paid(1, 100)], &[share(2, 90)]),
        Err(BalanceError::PaidNotOwed {
            paid: 100,
            owed: 90
        })
    );
    assert_eq!(balances, before);
}

#[test]
fn accepts_zero_shares_from_small_splits() {
    let balances = balances_with_equal_expense(1, 2, &[1, 2, 3]);
    assert_eq!(balances.of(member(1)), eur(1));
    assert_eq!(balances.of(member(2)), eur(-1));
    assert_eq!(balances.of(member(3)), eur(0));
}

#[test]
fn nets_changes_per_member_before_checking_for_overflow() {
    // The payer is also a participant: +100 and -50 net to +50, which
    // still fits although +100 alone would not.
    let mut balances = Balances::new(eur_currency());
    balances
        .record_payment(member(1), member(2), eur(i64::MAX - 50))
        .unwrap();
    let shares = Split::Equal(vec![member(1), member(2)])
        .apply(eur(100))
        .unwrap();
    balances.record_expense(&[paid(1, 100)], &shares).unwrap();
    assert_eq!(balances.of(member(1)), eur(i64::MAX));
    assert_eq!(balances.of(member(2)), eur(-i64::MAX));
}

#[test]
fn breaks_ties_by_member_id() {
    let mut balances = Balances::new(eur_currency());
    balances
        .record_payment(member(1), member(3), eur(100))
        .unwrap();
    balances
        .record_payment(member(2), member(4), eur(100))
        .unwrap();
    let transfers = balances.transfers();
    assert_eq!(transfers[0].from, member(3));
    assert_eq!(transfers[0].to, member(1));
}

/// Members 1 to 4 had dinner paid by 1; members 5 to 7 had lunch paid by
/// 5 and 6. Member 4 should pay 1, whom they know, and not 5, who is
/// owed more.
#[test]
fn prefers_creditors_the_debtor_knows() {
    let mut balances = balances_with_equal_expense(1, 4_000, &[1, 2, 3, 4]);
    let lunch = Split::Equal(vec![member(5), member(6), member(7), member(2), member(3)])
        .apply(eur(10_000))
        .unwrap();
    balances
        .record_expense(&[paid(5, 8_000), paid(6, 2_000)], &lunch)
        .unwrap();
    let transfers = balances.transfers();
    let from_four: Vec<_> = transfers.iter().filter(|t| t.from == member(4)).collect();
    assert_eq!(
        from_four,
        [&Transfer {
            from: member(4),
            to: member(1),
            amount: eur(1_000)
        }]
    );
    for transfer in &transfers {
        assert!(
            balances.knows(transfer.from, transfer.to),
            "{transfer:?} pays a stranger"
        );
    }
}

/// 1 owes 2 and 2 owes 3 the same: 2 is settled, and 1 has nobody they
/// know left to pay, so they pay 3.
#[test]
fn pays_a_stranger_when_nobody_known_is_owed() {
    let mut balances = Balances::new(eur_currency());
    balances
        .record_payment(member(2), member(1), eur(500))
        .unwrap();
    balances
        .record_payment(member(3), member(2), eur(500))
        .unwrap();
    assert_eq!(
        balances.transfers(),
        [Transfer {
            from: member(1),
            to: member(3),
            amount: eur(500)
        }]
    );
}

#[test]
fn balances_from_elsewhere_learn_who_knows_whom() {
    let net = [(member(1), 300), (member(2), 200), (member(3), -500)];
    let strangers = Balances::from_net(eur_currency(), net).unwrap();
    assert_eq!(strangers.transfers()[0].to, member(1));
    let known = strangers.with_acquaintances([(member(3), member(2))]);
    assert_eq!(known.transfers()[0].to, member(2));
}

/// The plain greedy match of the largest debtor with the largest creditor,
/// which the transfers follow when everyone knows everyone.
fn plain_greedy(balances: &Balances) -> Vec<Transfer> {
    let mut open: Vec<(MemberId, i64)> = balances.iter().map(|(m, a)| (m, a.minor())).collect();
    let mut transfers = Vec::new();
    loop {
        let largest = |open: &[(MemberId, i64)], sign: i64| {
            open.iter()
                .filter(|(_, a)| a.signum() == sign)
                .max_by_key(|&&(m, a)| (a.abs(), Reverse(m)))
                .copied()
        };
        let (Some((creditor, credit)), Some((debtor, debt))) =
            (largest(&open, 1), largest(&open, -1))
        else {
            return transfers;
        };
        let amount = credit.min(-debt);
        for (member, change) in [(creditor, -amount), (debtor, amount)] {
            open.iter_mut().find(|(m, _)| *m == member).unwrap().1 += change;
        }
        transfers.push(Transfer {
            from: debtor,
            to: creditor,
            amount: eur(amount),
        });
    }
}

#[derive(Debug, Clone)]
enum Entry {
    Expense {
        payers: Vec<usize>,
        participants: Vec<usize>,
        total: i64,
    },
    Payment {
        from: usize,
        to: usize,
        amount: i64,
    },
}

fn entry(members: usize) -> impl Strategy<Value = Entry> {
    prop_oneof![
        (
            prop::collection::btree_set(0..members, 1..=members),
            prop::collection::btree_set(0..members, 1..=members),
            1..10_000_000_i64,
        )
            .prop_map(|(payers, participants, total)| Entry::Expense {
                payers: payers.into_iter().collect(),
                participants: participants.into_iter().collect(),
                total,
            }),
        (0..members, 0..members, 1..10_000_000_i64)
            .prop_filter("different members", |(from, to, _)| from != to)
            .prop_map(|(from, to, amount)| Entry::Payment { from, to, amount }),
    ]
}

fn group() -> impl Strategy<Value = (Vec<MemberId>, Vec<Entry>)> {
    (2..10_usize).prop_flat_map(|size| {
        (
            prop::collection::btree_set(any::<u128>(), size)
                .prop_map(|ids| ids.into_iter().map(member).collect()),
            prop::collection::vec(entry(size), 0..30),
        )
    })
}

fn record(balances: &mut Balances, members: &[MemberId], entries: &[Entry]) {
    for entry in entries {
        match entry {
            Entry::Expense {
                payers,
                participants,
                total,
            } => {
                let split = |of: &[usize]| {
                    Split::Equal(of.iter().map(|&i| members[i]).collect())
                        .apply(eur(*total))
                        .unwrap()
                };
                balances
                    .record_expense(&split(payers), &split(participants))
                    .unwrap();
            }
            Entry::Payment { from, to, amount } => balances
                .record_payment(members[*from], members[*to], eur(*amount))
                .unwrap(),
        }
    }
}

proptest! {
    #[test]
    fn balances_always_add_up_to_zero((members, entries) in group()) {
        let mut balances = Balances::new(eur_currency());
        record(&mut balances, &members, &entries);
        let sum: i128 = balances.iter().map(|(_, m)| i128::from(m.minor())).sum();
        prop_assert_eq!(sum, 0);
    }

    #[test]
    fn transfers_settle_everything_with_at_most_n_minus_one((members, entries) in group()) {
        let mut balances = Balances::new(eur_currency());
        record(&mut balances, &members, &entries);
        let open = balances.iter().filter(|(_, m)| !m.is_zero()).count();
        let transfers = balances.transfers();

        prop_assert!(transfers.len() <= open.saturating_sub(1));
        for transfer in &transfers {
            prop_assert!(transfer.amount.is_positive());
            prop_assert!(balances.of(transfer.from).is_negative());
            prop_assert!(balances.of(transfer.to).is_positive());
        }

        for transfer in &transfers {
            balances.record_payment(transfer.from, transfer.to, transfer.amount).unwrap();
        }
        prop_assert!(balances.iter().all(|(_, m)| m.is_zero()));
    }

    #[test]
    fn everyone_knowing_everyone_settles_largest_with_largest((members, entries) in group()) {
        let mut balances = Balances::new(eur_currency());
        record(&mut balances, &members, &entries);
        let balances = balances.with_acquaintances(
            members.iter().flat_map(|&a| members.iter().map(move |&b| (a, b))),
        );
        prop_assert_eq!(balances.transfers(), plain_greedy(&balances));
    }
}

#[test]
fn balances_from_elsewhere_must_add_up() {
    let eur = Currency::from_code("EUR").unwrap();
    let balances =
        Balances::from_net(eur, [(member(1), 500), (member(2), -500), (member(3), 0)]).unwrap();
    assert_eq!(balances.iter().count(), 2);
    assert_eq!(balances.transfers().len(), 1);
    assert_eq!(
        Balances::from_net(eur, [(member(1), 500), (member(2), -400)]),
        Err(BalanceError::Unbalanced(100))
    );
}

#[test]
fn members_listed_twice_get_the_sum() {
    let eur = Currency::from_code("EUR").unwrap();
    let balances = Balances::from_net(
        eur,
        [(member(1), 500), (member(1), -200), (member(2), -300)],
    )
    .unwrap();
    assert_eq!(balances.of(member(1)), Money::new(300, eur));
    assert_eq!(balances.of(member(2)), Money::new(-300, eur));
}

proptest! {
    /// Balances made from any entries can be rebuilt from their net
    /// values, in any order and split into parts, with the same transfers.
    #[test]
    fn balances_rebuilt_from_net_values_settle_the_same(
        payments in prop::collection::vec((1_u128..6, 1_u128..6, 1_i64..1_000_000), 0..20),
    ) {
        let eur = Currency::from_code("EUR").unwrap();
        let mut recorded = Balances::new(eur);
        let mut parts = Vec::new();
        for &(from, to, minor) in &payments {
            if from != to {
                recorded
                    .record_payment(member(from), member(to), Money::new(minor, eur))
                    .unwrap();
                parts.push((member(from), minor));
                parts.push((member(to), -minor));
            }
        }
        parts.reverse();
        let pairs = payments.iter().map(|&(from, to, _)| (member(to), member(from)));
        let rebuilt = Balances::from_net(eur, parts).unwrap().with_acquaintances(pairs);
        prop_assert_eq!(rebuilt.iter().collect::<Vec<_>>(), recorded.iter().filter(|(_, m)| !m.is_zero()).collect::<Vec<_>>());
        prop_assert_eq!(rebuilt.transfers(), recorded.transfers());
    }
}
