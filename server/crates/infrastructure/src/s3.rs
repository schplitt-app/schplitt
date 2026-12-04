//! S3-compatible object storage for receipt files (ADR 0006): `SeaweedFS`,
//! Garage, Amazon S3 and others.

mod receipt_storage;

pub use receipt_storage::{S3Config, S3ReceiptStorage, StorageSetupError};
