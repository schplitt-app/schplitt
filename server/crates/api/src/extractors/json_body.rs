//! `JsonBody`: a JSON request body; malformed bodies get problem details.

use axum::extract::FromRequest;

use crate::problem_details::Problem;

#[derive(FromRequest)]
#[from_request(via(axum::Json), rejection(Problem))]
pub struct JsonBody<T>(pub T);
