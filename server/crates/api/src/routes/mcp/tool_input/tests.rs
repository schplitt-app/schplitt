//! Unit tests for turning the agents' input into API requests.

use serde_json::json;

use super::*;

fn expense(value: serde_json::Value) -> Result<CreateExpenseRequest, Problem> {
    serde_json::from_value::<ExpenseInput>(value)
        .unwrap()
        .into_request()
}

fn code(problem: &Problem) -> Option<&'static str> {
    problem.error_code()
}

fn dinner(split: &str, shares: &serde_json::Value) -> serde_json::Value {
    json!({
        "groupId": Uuid::nil(),
        "title": "Dinner",
        "spentOn": "2026-12-12",
        "amount": "42.50",
        "currency": "eur",
        "payers": [{ "memberId": Uuid::from_u128(1), "amount": "42.5" }],
        "split": split,
        "shares": shares.clone(),
    })
}

#[test]
fn converts_decimal_amounts_to_minor_units() {
    let request = expense(dinner(
        "equal",
        &json!([{ "memberId": Uuid::from_u128(1) }, { "memberId": Uuid::from_u128(2) }]),
    ))
    .unwrap();
    assert_eq!(request.amount, 4250);
    assert_eq!(request.currency, "EUR");
    assert_eq!(request.payers[0].amount, 4250);
    assert_eq!(request.split_method, SplitMethod::Equal);
    assert!(request.shares.iter().all(|share| share.value.is_none()));
}

#[test]
fn converts_share_values_by_split() {
    let shares = |values: [&str; 2]| {
        json!([
            { "memberId": Uuid::from_u128(1), "value": values[0] },
            { "memberId": Uuid::from_u128(2), "value": values[1] },
        ])
    };
    let values = |request: CreateExpenseRequest| -> Vec<Option<i64>> {
        request.shares.iter().map(|share| share.value).collect()
    };
    assert_eq!(
        values(expense(dinner("shares", &shares(["2", "1"]))).unwrap()),
        [Some(2), Some(1)]
    );
    assert_eq!(
        values(expense(dinner("percent", &shares(["66.67", "33.33"]))).unwrap()),
        [Some(6667), Some(3333)]
    );
    assert_eq!(
        values(expense(dinner("exact", &shares(["30", "12.50"]))).unwrap()),
        [Some(3000), Some(1250)]
    );
    assert_eq!(
        expense(dinner("shares", &shares(["1.5", "1"])))
            .map_err(|problem| code(&problem))
            .err(),
        Some(Some("invalid_split"))
    );
    assert_eq!(
        expense(dinner("percent", &shares(["33.333", "66.667"])))
            .map_err(|problem| code(&problem))
            .err(),
        Some(Some("invalid_split"))
    );
}

#[test]
fn refuses_amounts_it_could_misread() {
    for amount in ["1,000.00", "42,50", "-5", "4.255"] {
        let mut input = dinner("equal", &json!([{ "memberId": Uuid::from_u128(1) }]));
        input["amount"] = json!(amount);
        assert_eq!(
            expense(input).map_err(|problem| code(&problem)).err(),
            Some(Some("invalid_amount")),
            "{amount}"
        );
    }
    let mut input = dinner("equal", &json!([{ "memberId": Uuid::from_u128(1) }]));
    input["currency"] = json!("XYZ");
    assert_eq!(
        expense(input).map_err(|problem| code(&problem)).err(),
        Some(Some("unknown_currency"))
    );
}

#[test]
fn keeps_the_version_and_ids_of_updates() {
    let mut input = dinner("equal", &json!([{ "memberId": Uuid::from_u128(1) }]));
    input["expenseId"] = json!(Uuid::from_u128(9));
    input["version"] = json!(3);
    let (id, request) = serde_json::from_value::<ExpenseUpdate>(input)
        .unwrap()
        .into_request()
        .unwrap();
    assert_eq!(id, Uuid::from_u128(9));
    assert_eq!(request.version, 3);
    assert_eq!(request.amount, 4250);

    let payment = json!({
        "groupId": Uuid::nil(),
        "paymentId": Uuid::from_u128(7),
        "version": 2,
        "fromMemberId": Uuid::from_u128(1),
        "toMemberId": Uuid::from_u128(2),
        "amount": "30",
        "currency": "JPY",
        "paidOn": "2026-12-12",
    });
    let (id, request) = serde_json::from_value::<PaymentUpdate>(payment)
        .unwrap()
        .into_request()
        .unwrap();
    assert_eq!(
        (id, request.version, request.amount),
        (Uuid::from_u128(7), 2, 30)
    );
}
