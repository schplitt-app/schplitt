//! Paged lists of entries: the query parameters, and cursors as text,
//! `2026-11-01_<ID>`, which clients pass on as they are.

use std::fmt::Display;

use application::ports::{PageCursor, PageSize};
use chrono::NaiveDate;
use serde::Deserialize;
use utoipa::IntoParams;
use uuid::Uuid;

use crate::problem_details::Problem;

#[derive(Debug, Deserialize, IntoParams)]
#[into_params(parameter_in = Query)]
pub struct PageQuery {
    /// Entries per page, 1 to 200; 50 by default.
    #[param(minimum = 1, maximum = 200)]
    pub limit: Option<usize>,
    /// `nextCursor` of the previous page.
    pub cursor: Option<String>,
}

impl PageQuery {
    /// # Errors
    ///
    /// 422 `invalid_limit` or `invalid_cursor`.
    pub(crate) fn parse<Id: From<Uuid>>(
        &self,
    ) -> Result<(PageSize, Option<PageCursor<Id>>), Problem> {
        let size = match self.limit {
            None => PageSize::default(),
            Some(limit) => PageSize::new(limit).ok_or_else(|| {
                Problem::invalid("invalid_limit", "`limit` is between 1 and 200.")
            })?,
        };
        let after = self.cursor.as_deref().map(parse).transpose()?;
        Ok((size, after))
    }
}

/// # Errors
///
/// 422 `invalid_cursor` for anything a page did not hand out.
pub(crate) fn parse<Id: From<Uuid>>(input: &str) -> Result<PageCursor<Id>, Problem> {
    let invalid = || {
        Problem::invalid(
            "invalid_cursor",
            "Pass `nextCursor` of the previous page as it is.",
        )
    };
    let (date, id) = input.split_once('_').ok_or_else(invalid)?;
    Ok(PageCursor {
        date: NaiveDate::parse_from_str(date, "%Y-%m-%d").map_err(|_| invalid())?,
        id: Uuid::parse_str(id).map_err(|_| invalid())?.into(),
    })
}

pub(crate) fn format<Id: Display>(cursor: &PageCursor<Id>) -> String {
    format!("{}_{}", cursor.date, cursor.id)
}
