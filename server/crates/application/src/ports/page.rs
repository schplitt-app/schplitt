//! Pages of a group's entries, newest first, with a cursor for the next
//! page (keyset pagination, ADR 0005).

use chrono::NaiveDate;

/// Where a page ends: the next page starts after this entry. Lists run
/// from the newest date to the oldest, and within a day from the latest
/// ID to the earliest.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct PageCursor<Id> {
    pub date: NaiveDate,
    pub id: Id,
}

/// Some of a group's entries, and where the next page starts if there
/// are more.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct Page<T, Id> {
    pub items: Vec<T>,
    pub next: Option<PageCursor<Id>>,
}

impl<T, Id> Page<T, Id> {
    /// The first `size` of `fetched`, which holds up to one entry more
    /// than asked for to tell whether there is another page.
    pub fn of_fetched(
        mut fetched: Vec<T>,
        size: usize,
        cursor: impl Fn(&T) -> PageCursor<Id>,
    ) -> Self {
        let more = fetched.len() > size;
        fetched.truncate(size);
        let next = if more {
            fetched.last().map(cursor)
        } else {
            None
        };
        Self {
            items: fetched,
            next,
        }
    }
}

/// How many entries a page holds: 1 to [`PageSize::MAX`], 50 by default.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct PageSize(usize);

impl PageSize {
    pub const MAX: usize = 200;

    /// `None` unless `size` is between 1 and [`PageSize::MAX`].
    #[must_use]
    pub fn new(size: usize) -> Option<Self> {
        (1..=Self::MAX).contains(&size).then_some(Self(size))
    }

    #[must_use]
    pub const fn get(self) -> usize {
        self.0
    }
}

impl Default for PageSize {
    fn default() -> Self {
        Self(50)
    }
}
