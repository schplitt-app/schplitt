//! `ThumbnailMaker` that draws a fixed picture for JPEGs and PNGs.

use async_trait::async_trait;
use bytes::Bytes;
use domain::ReceiptType;

use crate::ports::ThumbnailMaker;

#[derive(Debug, Default)]
pub struct FixedThumbnailMaker;

impl FixedThumbnailMaker {
    /// What every thumbnail holds.
    pub const PICTURE: &'static [u8] = b"\xFF\xD8\xFFthumbnail";
}

#[async_trait]
impl ThumbnailMaker for FixedThumbnailMaker {
    async fn make(&self, kind: ReceiptType, _content: Bytes) -> Option<Bytes> {
        matches!(kind, ReceiptType::Jpeg | ReceiptType::Png)
            .then(|| Bytes::from_static(Self::PICTURE))
    }
}
