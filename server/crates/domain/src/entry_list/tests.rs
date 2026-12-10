//! Unit tests for lists of expenses and payments.

use uuid::Uuid;

use super::*;
use crate::currency::Currency;
use crate::entry::Note;
use crate::expense::{ExpenseDetails, ExpenseId, ExpenseTitle, Payers};
use crate::money::Money;
use crate::payment::{PaymentDetails, PaymentId};
use crate::split::{Split, SplitMethod};

fn member(n: u128) -> MemberId {
    MemberId::from(Uuid::from_u128(n))
}

fn day(month: u32, day: u32) -> NaiveDate {
    NaiveDate::from_ymd_opt(2026, month, day).unwrap()
}

fn eur(minor: i64) -> Money {
    Money::new(minor, Currency::from_code("EUR").unwrap())
}

/// "Dinner" on 4 November, paid by members 1 and 3 and shared by 1 and 2.
fn dinner(note: Option<&str>) -> Entry {
    let details = ExpenseDetails {
        title: ExpenseTitle::parse("Dinner at Café Luso").unwrap(),
        category: Some(CategoryId::from_uuid(Uuid::from_u128(7))),
        spent_on: day(11, 4),
        amount: eur(4200),
        rate: None,
        payers: Payers::new([(member(1), 2000), (member(3), 2200)]).unwrap(),
        split: Split::from_values(SplitMethod::Equal, [(member(1), None), (member(2), None)])
            .unwrap(),
        note: note.and_then(|note| Note::parse(note).unwrap()),
    };
    let amounts = details
        .amounts(Currency::from_code("EUR").unwrap())
        .unwrap();
    Entry::Expense(Expense {
        id: ExpenseId::from_uuid(Uuid::from_u128(100)),
        details,
        amounts,
        created_by: Some(member(1)),
        version: 1,
        receipts: 0,
    })
}

/// Member 2 pays member 1 back on 5 November.
fn payback(note: Option<&str>) -> Entry {
    Entry::Payment(Payment {
        id: PaymentId::from_uuid(Uuid::from_u128(200)),
        details: PaymentDetails {
            from: member(2),
            to: member(1),
            amount: eur(2100),
            rate: None,
            paid_on: day(11, 5),
            note: note.and_then(|note| Note::parse(note).unwrap()),
        },
        base_amount: eur(2100),
        created_by: Some(member(2)),
        version: 1,
    })
}

fn search(text: &str) -> EntryFilter {
    EntryFilter {
        text: SearchText::parse(text).unwrap(),
        ..EntryFilter::default()
    }
}

#[test]
fn entries_give_their_date_and_id() {
    assert_eq!(dinner(None).date(), day(11, 4));
    assert_eq!(dinner(None).id(), Uuid::from_u128(100));
    assert_eq!(payback(None).date(), day(11, 5));
    assert_eq!(payback(None).id(), Uuid::from_u128(200));
}

#[test]
fn search_texts_are_trimmed_composed_and_limited() {
    let text = SearchText::parse("  Cafe\u{301} ").unwrap().unwrap();
    assert_eq!(text.as_str(), "Café");
    assert_eq!(SearchText::parse("   "), Ok(None));
    assert!(SearchText::parse(&"a".repeat(MAX_SEARCH_CHARS)).is_ok());
    assert_eq!(
        SearchText::parse(&"a".repeat(MAX_SEARCH_CHARS + 1)),
        Err(SearchTooLong)
    );
}

#[test]
fn search_ignores_case() {
    let text = SearchText::parse("LUSO").unwrap().unwrap();
    assert!(text.found_in("Café Luso"));
    assert!(SearchText::parse("café").unwrap().unwrap().found_in("CAFÉ"));
    assert!(!text.found_in("Lisbon"));
}

#[test]
fn no_filter_shows_everything() {
    assert!(EntryFilter::default().matches(&dinner(None)));
    assert!(EntryFilter::default().matches(&payback(None)));
}

#[test]
fn search_looks_at_titles_and_notes() {
    assert!(search("dinner").matches(&dinner(None)));
    assert!(search("wine").matches(&dinner(Some("Pizza and wine"))));
    assert!(!search("wine").matches(&dinner(None)));
    assert!(search("cash").matches(&payback(Some("In cash"))));
    assert!(!search("cash").matches(&payback(None)));
}

#[test]
fn periods_include_both_ends() {
    let filter = EntryFilter {
        period: Period::new(Some(day(11, 4)), Some(day(11, 4))).unwrap(),
        ..EntryFilter::default()
    };
    assert!(filter.matches(&dinner(None)));
    assert!(!filter.matches(&payback(None)));
}

#[test]
fn a_category_leaves_payments_out() {
    let food = EntryFilter {
        category: CategoryFilter::Only(CategoryId::from_uuid(Uuid::from_u128(7))),
        ..EntryFilter::default()
    };
    assert!(food.matches(&dinner(None)));
    assert!(!food.matches(&payback(None)));

    let uncategorized = EntryFilter {
        category: CategoryFilter::Uncategorized,
        ..EntryFilter::default()
    };
    assert!(!uncategorized.matches(&dinner(None)));
    assert!(!uncategorized.matches(&payback(None)));
}

#[test]
fn members_match_as_payer_participant_sender_or_receiver() {
    let of = |n| EntryFilter {
        member: Some(member(n)),
        ..EntryFilter::default()
    };
    assert!(of(1).matches(&dinner(None)));
    assert!(of(2).matches(&dinner(None)));
    assert!(of(3).matches(&dinner(None)));
    assert!(!of(4).matches(&dinner(None)));
    assert!(of(1).matches(&payback(None)));
    assert!(of(2).matches(&payback(None)));
    assert!(!of(3).matches(&payback(None)));
}

#[test]
fn category_parts_split_the_choice_for_queries() {
    let food = CategoryId::from_uuid(Uuid::from_u128(7));
    let with = |category| EntryFilter {
        category,
        ..EntryFilter::default()
    };
    assert_eq!(with(CategoryFilter::All).category_parts(), (false, None));
    assert_eq!(
        with(CategoryFilter::Uncategorized).category_parts(),
        (true, None)
    );
    assert_eq!(
        with(CategoryFilter::Only(food)).category_parts(),
        (false, Some(food))
    );
}
