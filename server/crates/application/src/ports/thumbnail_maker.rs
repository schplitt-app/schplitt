//! Port: small pictures of photo receipts, so lists of receipts do not
//! load whole photos (ADR 0006).

use async_trait::async_trait;
use bytes::Bytes;
use domain::ReceiptType;

#[async_trait]
pub trait ThumbnailMaker: Send + Sync {
    /// A JPEG at most [`THUMBNAIL_SIZE`] pixels wide and high, turned
    /// the way the photo is meant to be seen. `None` for a kind it does not
    /// draw (HEIC, PDF) and for a file it cannot read; the receipt then
    /// has no thumbnail.
    async fn make(&self, kind: ReceiptType, content: Bytes) -> Option<Bytes>;
}

/// The longer side of a thumbnail, in pixels: sharp in a 56-pixel tile at
/// four times the density, and a few kilobytes.
pub const THUMBNAIL_SIZE: u32 = 256;
