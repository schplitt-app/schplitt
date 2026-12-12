//! What AI agents pass to the tools, and how it becomes the REST API's
//! requests. Amounts arrive as decimal strings in the major unit (`42.50`
//! EUR), which models get right far more often than minor units, and are
//! converted exactly (ADR 0003).

use chrono::NaiveDate;
use domain::{Money, ParseMoneyError, parse_fixed_point};
use schemars::JsonSchema;
use serde::Deserialize;
use uuid::Uuid;

use crate::problem_details::Problem;
use crate::routes::entry::EntryQuery;
use crate::routes::expense::{
    CreateExpenseRequest, PayerRequest, ShareRequest, SplitMethod, UpdateExpenseRequest,
};
use crate::routes::group::currency;
use crate::routes::payment::{CreatePaymentRequest, UpdatePaymentRequest};

#[derive(Debug, Deserialize, JsonSchema)]
#[serde(rename_all = "camelCase", deny_unknown_fields)]
pub(crate) struct GroupInput {
    /// The group's ID, from `list_groups`.
    pub group_id: Uuid,
}

#[derive(Debug, Deserialize, JsonSchema)]
#[serde(rename_all = "camelCase", deny_unknown_fields)]
pub(crate) struct EntriesInput {
    pub group_id: Uuid,
    /// Text an expense's title or note, or a payment's note, contains.
    #[serde(default)]
    pub search: Option<String>,
    /// Only entries this member paid, shares, sent or received.
    #[serde(default)]
    pub member_id: Option<Uuid>,
    /// The first day, `YYYY-MM-DD`.
    #[serde(default)]
    pub from: Option<NaiveDate>,
    /// The last day, `YYYY-MM-DD`.
    #[serde(default)]
    pub to: Option<NaiveDate>,
    /// 1 to 200; 50 if left out.
    #[serde(default)]
    pub limit: Option<usize>,
    /// `nextCursor` of the previous page, with the same filters.
    #[serde(default)]
    pub cursor: Option<String>,
}

impl From<EntriesInput> for EntryQuery {
    fn from(input: EntriesInput) -> Self {
        Self {
            limit: input.limit,
            cursor: input.cursor,
            q: input.search,
            category: None,
            member: input.member_id,
            from: input.from,
            to: input.to,
        }
    }
}

#[derive(Debug, Deserialize, JsonSchema)]
#[serde(rename_all = "camelCase", deny_unknown_fields)]
pub(crate) struct ExpenseRef {
    pub group_id: Uuid,
    pub expense_id: Uuid,
}

#[derive(Debug, Deserialize, JsonSchema)]
#[serde(rename_all = "camelCase", deny_unknown_fields)]
pub(crate) struct PaymentRef {
    pub group_id: Uuid,
    pub payment_id: Uuid,
}

/// How an expense is split.
#[derive(Debug, Clone, Copy, Deserialize, JsonSchema)]
#[serde(rename_all = "lowercase")]
pub(crate) enum Split {
    /// Everyone pays the same; leave `value` out.
    Equal,
    /// By whole-number weights in `value`, such as "2" for a couple.
    Shares,
    /// By percentages in `value`, such as "33.33", adding up to 100.
    Percent,
    /// By fixed amounts in `value`, such as "12.50", adding up to `amount`.
    Exact,
}

#[derive(Debug, Deserialize, JsonSchema)]
#[serde(rename_all = "camelCase", deny_unknown_fields)]
pub(crate) struct Payer {
    /// A member's ID, from `get_group`.
    pub member_id: Uuid,
    /// What they paid, as a decimal string in the expense's currency,
    /// such as "42.50".
    pub amount: String,
}

#[derive(Debug, Deserialize, JsonSchema)]
#[serde(rename_all = "camelCase", deny_unknown_fields)]
pub(crate) struct Share {
    /// A member's ID, from `get_group`.
    pub member_id: Uuid,
    /// As `split` says; left out for an equal split.
    #[serde(default)]
    pub value: Option<String>,
}

#[derive(Debug, Deserialize, JsonSchema)]
#[serde(rename_all = "camelCase", deny_unknown_fields)]
pub(crate) struct ExpenseInput {
    pub group_id: Uuid,
    /// What it was for, 1 to 200 characters.
    pub title: String,
    /// A category's ID from `list_categories`; left out for none.
    #[serde(default)]
    pub category_id: Option<Uuid>,
    /// The day the money was spent, `YYYY-MM-DD`.
    pub spent_on: NaiveDate,
    /// The total, as a decimal string such as "42.50"; no thousands
    /// separators.
    pub amount: String,
    /// ISO 4217 code, such as "EUR"; usually the group's base currency.
    pub currency: String,
    /// Only for another currency than the group's: how many units of the
    /// base currency one unit is worth, such as "0.9234". Left out, the
    /// server takes the ECB rate of the day.
    #[serde(default)]
    pub exchange_rate: Option<String>,
    /// Who paid, adding up to `amount`.
    pub payers: Vec<Payer>,
    pub split: Split,
    /// Everyone who shares the expense, each once.
    pub shares: Vec<Share>,
    /// Up to 2000 characters.
    #[serde(default)]
    pub note: Option<String>,
}

// `deny_unknown_fields` does not work with `flatten`; the flattened
// input refuses unknown fields itself.
#[derive(Debug, Deserialize, JsonSchema)]
#[serde(rename_all = "camelCase")]
pub(crate) struct ExpenseUpdate {
    pub expense_id: Uuid,
    /// `version` of the expense as `get_expense` returned it.
    pub version: i64,
    /// All fields of the expense, also the unchanged ones.
    #[serde(flatten)]
    pub expense: ExpenseInput,
}

#[derive(Debug, Deserialize, JsonSchema)]
#[serde(rename_all = "camelCase", deny_unknown_fields)]
pub(crate) struct PaymentInput {
    pub group_id: Uuid,
    /// The member who paid back.
    pub from_member_id: Uuid,
    /// The member who received it.
    pub to_member_id: Uuid,
    /// A decimal string such as "30.00".
    pub amount: String,
    /// ISO 4217 code, such as "EUR".
    pub currency: String,
    /// As for expenses.
    #[serde(default)]
    pub exchange_rate: Option<String>,
    /// `YYYY-MM-DD`.
    pub paid_on: NaiveDate,
    #[serde(default)]
    pub note: Option<String>,
}

// `deny_unknown_fields` does not work with `flatten`; the flattened
// input refuses unknown fields itself.
#[derive(Debug, Deserialize, JsonSchema)]
#[serde(rename_all = "camelCase")]
pub(crate) struct PaymentUpdate {
    pub payment_id: Uuid,
    /// `version` of the payment as `get_payment` returned it.
    pub version: i64,
    #[serde(flatten)]
    pub payment: PaymentInput,
}

impl ExpenseInput {
    /// The REST request; amounts in minor units.
    pub(crate) fn into_request(self) -> Result<CreateExpenseRequest, Problem> {
        let code = self.currency.trim().to_ascii_uppercase();
        let money = |input: &str| -> Result<i64, Problem> {
            Ok(Money::parse_decimal(input.trim(), currency(&code)?)
                .map_err(invalid_amount)?
                .minor())
        };
        let payers = self
            .payers
            .iter()
            .map(|payer| {
                Ok(PayerRequest {
                    member_id: payer.member_id,
                    amount: money(&payer.amount)?,
                })
            })
            .collect::<Result<_, Problem>>()?;
        let shares = self
            .shares
            .iter()
            .map(|share| {
                let value = share
                    .value
                    .as_deref()
                    .map(|value| match self.split {
                        Split::Equal | Split::Shares => weight(value),
                        Split::Percent => basis_points(value),
                        Split::Exact => money(value),
                    })
                    .transpose()?;
                Ok(ShareRequest {
                    member_id: share.member_id,
                    value,
                })
            })
            .collect::<Result<_, Problem>>()?;
        Ok(CreateExpenseRequest {
            title: self.title,
            category_id: self.category_id,
            spent_on: self.spent_on,
            amount: money(&self.amount)?,
            currency: code,
            exchange_rate: self.exchange_rate,
            payers,
            split_method: match self.split {
                Split::Equal => SplitMethod::Equal,
                Split::Shares => SplitMethod::Shares,
                Split::Percent => SplitMethod::Percent,
                Split::Exact => SplitMethod::Exact,
            },
            shares,
            note: self.note,
        })
    }
}

impl ExpenseUpdate {
    pub(crate) fn into_request(self) -> Result<(Uuid, UpdateExpenseRequest), Problem> {
        let request = self.expense.into_request()?;
        Ok((
            self.expense_id,
            UpdateExpenseRequest {
                version: self.version,
                title: request.title,
                category_id: request.category_id,
                spent_on: request.spent_on,
                amount: request.amount,
                currency: request.currency,
                exchange_rate: request.exchange_rate,
                payers: request.payers,
                split_method: request.split_method,
                shares: request.shares,
                note: request.note,
            },
        ))
    }
}

impl PaymentInput {
    pub(crate) fn into_request(self) -> Result<CreatePaymentRequest, Problem> {
        let code = self.currency.trim().to_ascii_uppercase();
        let amount = Money::parse_decimal(self.amount.trim(), currency(&code)?)
            .map_err(invalid_amount)?
            .minor();
        Ok(CreatePaymentRequest {
            from_member_id: self.from_member_id,
            to_member_id: self.to_member_id,
            amount,
            currency: code,
            exchange_rate: self.exchange_rate,
            paid_on: self.paid_on,
            note: self.note,
        })
    }
}

impl PaymentUpdate {
    pub(crate) fn into_request(self) -> Result<(Uuid, UpdatePaymentRequest), Problem> {
        let request = self.payment.into_request()?;
        Ok((
            self.payment_id,
            UpdatePaymentRequest {
                version: self.version,
                from_member_id: request.from_member_id,
                to_member_id: request.to_member_id,
                amount: request.amount,
                currency: request.currency,
                exchange_rate: request.exchange_rate,
                paid_on: request.paid_on,
                note: request.note,
            },
        ))
    }
}

fn invalid_amount(error: ParseMoneyError) -> Problem {
    Problem::invalid(
        "invalid_amount",
        match error {
            ParseMoneyError::Invalid => {
                "Amounts are decimal strings with a dot, such as \"42.50\", without signs or thousands separators."
            }
            ParseMoneyError::TooManyDecimals => {
                "The amount has more decimals than the currency, such as 0 for JPY or 2 for EUR."
            }
            ParseMoneyError::Overflow => "The amount is too large.",
        },
    )
}

/// A whole-number weight such as `2`.
fn weight(input: &str) -> Result<i64, Problem> {
    let input = input.trim();
    if input.bytes().all(|byte| byte.is_ascii_digit())
        && let Ok(value) = input.parse()
    {
        return Ok(value);
    }
    Err(Problem::invalid(
        "invalid_split",
        "Weights are whole numbers such as \"2\".",
    ))
}

/// A percentage with up to two decimals, such as `33.33`, in basis points.
fn basis_points(input: &str) -> Result<i64, Problem> {
    parse_fixed_point(input.trim(), 2).map_err(|_| {
        Problem::invalid(
            "invalid_split",
            "Percentages are decimal strings with up to two decimals, such as \"33.33\".",
        )
    })
}

#[cfg(test)]
mod tests;
