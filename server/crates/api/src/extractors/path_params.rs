//! `PathParams`: values from the path; an ID that is not a UUID answers
//! 404, because it cannot name anything.

use axum::extract::FromRequestParts;

use crate::problem_details::Problem;

#[derive(FromRequestParts)]
#[from_request(via(axum::extract::Path), rejection(Problem))]
pub struct PathParams<T>(pub T);
