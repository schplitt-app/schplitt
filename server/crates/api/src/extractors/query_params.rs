//! `QueryParams`: values from the query string; malformed ones get
//! problem details.

use axum::extract::FromRequestParts;

use crate::problem_details::Problem;

#[derive(FromRequestParts)]
#[from_request(via(axum::extract::Query), rejection(Problem))]
pub struct QueryParams<T>(pub T);
