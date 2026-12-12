//! Use cases, access policies and ports (traits) that infrastructure adapters
//! implement. Depends only on `domain`.

pub mod acting;
pub mod policies;
pub mod ports;
#[cfg(any(test, feature = "testing"))]
pub mod testing;
pub mod use_cases;
