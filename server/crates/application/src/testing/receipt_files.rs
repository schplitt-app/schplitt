//! Files to upload as receipts in tests.

use bytes::Bytes;
use uuid::Uuid;

use domain::ReceiptId;

/// A small file that passes as a JPEG; `n` makes its content differ.
#[must_use]
pub fn jpeg(n: u8) -> Bytes {
    Bytes::from(vec![
        0xFF, 0xD8, 0xFF, 0xE0, 0, 0x10, b'J', b'F', b'I', b'F', n,
    ])
}

/// A receipt ID, a `UUIDv7` that differs by `n`.
#[must_use]
pub fn receipt_id(n: u128) -> ReceiptId {
    ReceiptId::from_uuid(Uuid::from_u128(
        0x0190_0000_0000_7000_8000_0000_0000_0000 + n,
    ))
}
