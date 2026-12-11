//! Where a user wants to be paid back (ADR 0011): their own in `/me`, a
//! co-member's on request, never in group responses or pulls.

use axum::Json;
use axum::extract::State;
use axum::http::{HeaderValue, header};
use axum::response::{IntoResponse, Response};
use domain::{GroupId, Iban, MemberId, PayPalMe, PayeeDetails, PayeeError, WeroContact};
use serde::{Deserialize, Serialize};
use utoipa::ToSchema;
use uuid::Uuid;

use crate::extractors::{CurrentUser, PathParams};
use crate::problem_details::{Problem, ProblemBody};
use crate::routes::group::problem;
use crate::state::AppState;

/// Where a user wants to be paid back; each part `null` if not saved.
/// Schplitt moves no money.
#[derive(Debug, Serialize, PartialEq, Eq, ToSchema)]
#[serde(rename_all = "camelCase")]
pub struct PaymentDetailsResponse {
    /// A PayPal.Me name, letters and digits only.
    #[schema(required, example = "AliceA1")]
    pub paypal_me: Option<String>,
    /// `https://paypal.me/<name>`, never with an amount; the only link to
    /// open.
    #[schema(required, example = "https://paypal.me/AliceA1")]
    pub paypal_me_link: Option<String>,
    /// In its electronic form, without spaces.
    #[schema(required, example = "DE89370400440532013000")]
    pub iban: Option<String>,
    /// Whose account the IBAN is, if not the user's own name.
    #[schema(required)]
    pub account_holder: Option<String>,
    /// An international phone number (`+49…`) or an e-mail address.
    #[schema(required, example = "+491701234567")]
    pub wero: Option<String>,
}

impl From<&PayeeDetails> for PaymentDetailsResponse {
    fn from(details: &PayeeDetails) -> Self {
        Self {
            paypal_me: details.paypal_me().map(|name| name.as_str().to_owned()),
            paypal_me_link: details.paypal_me().map(PayPalMe::link),
            iban: details.iban().map(|iban| iban.as_str().to_owned()),
            account_holder: details
                .account_holder()
                .map(|holder| holder.as_str().to_owned()),
            wero: details.wero().map(|wero| wero.as_str().to_owned()),
        }
    }
}

/// Where the user wants to be paid back. Replaces what was saved: a part
/// left out, `null` or blank is cleared.
#[derive(Debug, Deserialize, ToSchema)]
#[serde(rename_all = "camelCase", deny_unknown_fields)]
pub struct PaymentDetailsRequest {
    /// A PayPal.Me name, or the user's own `paypal.me/<name>` link, of
    /// which only the name is kept.
    #[serde(default)]
    pub paypal_me: Option<String>,
    /// Spaces and lower case allowed.
    #[serde(default)]
    pub iban: Option<String>,
    /// Only with an IBAN, 1 to 70 characters.
    #[serde(default)]
    pub account_holder: Option<String>,
    /// A phone number starting with `+` or `00`, or an e-mail address.
    #[serde(default)]
    pub wero: Option<String>,
}

impl PaymentDetailsRequest {
    /// The details to save.
    ///
    /// # Errors
    ///
    /// 422 `invalid_paypal_me`, `invalid_iban`, `invalid_account_holder`,
    /// `invalid_wero` or `holder_without_iban`.
    pub(crate) fn parse(&self) -> Result<PayeeDetails, Problem> {
        fn given(value: Option<&String>) -> Option<&str> {
            value
                .map(|text| text.trim())
                .filter(|text| !text.is_empty())
        }
        let paypal_me = given(self.paypal_me.as_ref())
            .map(PayPalMe::parse)
            .transpose()
            .map_err(invalid)?;
        let iban = given(self.iban.as_ref())
            .map(Iban::parse)
            .transpose()
            .map_err(invalid)?;
        let holder = given(self.account_holder.as_ref())
            .map(PayeeDetails::parse_account_holder)
            .transpose()
            .map_err(invalid)?;
        let wero = given(self.wero.as_ref())
            .map(WeroContact::parse)
            .transpose()
            .map_err(invalid)?;
        PayeeDetails::new(paypal_me, iban, holder, wero).map_err(invalid)
    }
}

fn invalid(error: PayeeError) -> Problem {
    match error {
        PayeeError::InvalidPayPalMe => Problem::invalid(
            "invalid_paypal_me",
            "Enter a PayPal.Me name of letters and digits, or your paypal.me link.",
        ),
        PayeeError::InvalidIban => Problem::invalid(
            "invalid_iban",
            "The IBAN does not fit its country or its check digits.",
        ),
        PayeeError::InvalidAccountHolder => Problem::invalid(
            "invalid_account_holder",
            "The account holder needs 1 to 70 visible characters.",
        ),
        PayeeError::InvalidWero => Problem::invalid(
            "invalid_wero",
            "Enter a phone number starting with + or 00, or an e-mail address.",
        ),
        PayeeError::HolderWithoutIban => {
            Problem::invalid("holder_without_iban", "An account holder needs an IBAN.")
        }
    }
}

/// Where a co-member wants to be paid back, to show next to a transfer.
#[utoipa::path(
    get,
    path = "/groups/{groupId}/members/{memberId}/payment-details",
    tag = "members",
    operation_id = "getMemberPaymentDetails",
    description = "Only for current members of the group, about a current member with \
        an account who saved some. Clients keep the answer in memory only (ADR 0011).",
    params(
        ("groupId" = Uuid, Path, description = "The group's ID"),
        ("memberId" = Uuid, Path, description = "The member's ID"),
    ),
    responses(
        (status = OK, description = "The member's payment details", body = PaymentDetailsResponse),
        (status = UNAUTHORIZED, description = "Not signed in", body = ProblemBody, content_type = "application/problem+json"),
        (status = FORBIDDEN, description = "`account_pending`: the account waits for approval", body = ProblemBody, content_type = "application/problem+json"),
        (status = NOT_FOUND, description = "No such group or member, the user or the member is not a current member, the member has no account or saved nothing", body = ProblemBody, content_type = "application/problem+json"),
    ),
)]
pub(crate) async fn get_member_payment_details(
    State(state): State<AppState>,
    CurrentUser(user): CurrentUser,
    PathParams((group_id, member_id)): PathParams<(Uuid, Uuid)>,
) -> Result<Response, Problem> {
    let details = state
        .get_payee_details
        .of_member(
            user.id,
            GroupId::from_uuid(group_id),
            MemberId::from_uuid(member_id),
        )
        .await
        .map_err(problem)?;
    let mut response = Json(PaymentDetailsResponse::from(&details)).into_response();
    // Not to be kept by a browser or a proxy (ADR 0011).
    response
        .headers_mut()
        .insert(header::CACHE_CONTROL, HeaderValue::from_static("no-store"));
    Ok(response)
}
