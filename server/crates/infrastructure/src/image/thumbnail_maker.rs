//! `ThumbnailMaker` adapter: scales JPEG and PNG receipts down with the
//! `image` crate, on a blocking thread.

use std::io::Cursor;

use application::ports::{THUMBNAIL_SIZE, ThumbnailMaker};
use async_trait::async_trait;
use bytes::Bytes;
use domain::ReceiptType;
use image::codecs::jpeg::JpegEncoder;
use image::{ImageDecoder, ImageReader, Limits};

/// A decoded picture may take this much memory; a 10 MiB file can claim
/// far more in its header. 64 megapixels at four bytes each is 256 MiB.
const MAX_ALLOC: u64 = 256 * 1024 * 1024;

/// JPEG quality of thumbnails.
const QUALITY: u8 = 80;

/// Pictures decoded at once. Uploads at the same moment all pass the
/// hourly limit, and each decode may take [`MAX_ALLOC`]; the others wait.
const AT_ONCE: usize = 2;

#[derive(Debug)]
pub struct ImageThumbnailMaker {
    decoding: tokio::sync::Semaphore,
}

impl Default for ImageThumbnailMaker {
    fn default() -> Self {
        Self {
            decoding: tokio::sync::Semaphore::new(AT_ONCE),
        }
    }
}

#[async_trait]
impl ThumbnailMaker for ImageThumbnailMaker {
    async fn make(&self, kind: ReceiptType, content: Bytes) -> Option<Bytes> {
        let format = match kind {
            ReceiptType::Jpeg => image::ImageFormat::Jpeg,
            ReceiptType::Png => image::ImageFormat::Png,
            ReceiptType::Heic | ReceiptType::Pdf => return None,
        };
        // The semaphore is never closed.
        let _turn = self.decoding.acquire().await.ok()?;
        match tokio::task::spawn_blocking(move || draw(format, &content)).await {
            Ok(Ok(thumbnail)) => Some(thumbnail),
            Ok(Err(error)) => {
                tracing::warn!(error = %error, "cannot draw a receipt's thumbnail");
                None
            }
            Err(error) => {
                tracing::warn!(error = %error, "drawing a receipt's thumbnail failed");
                None
            }
        }
    }
}

fn draw(format: image::ImageFormat, content: &[u8]) -> image::ImageResult<Bytes> {
    let mut reader = ImageReader::with_format(Cursor::new(content), format);
    let mut limits = Limits::default();
    limits.max_alloc = Some(MAX_ALLOC);
    reader.limits(limits);
    let mut decoder = reader.into_decoder()?;
    let orientation = decoder.orientation()?;
    let mut picture = image::DynamicImage::from_decoder(decoder)?;
    picture.apply_orientation(orientation);
    if picture.width() > THUMBNAIL_SIZE || picture.height() > THUMBNAIL_SIZE {
        picture = picture.thumbnail(THUMBNAIL_SIZE, THUMBNAIL_SIZE);
    }
    let thumbnail = picture.into_rgb8();
    let mut out = Vec::new();
    JpegEncoder::new_with_quality(&mut out, QUALITY).encode_image(&thumbnail)?;
    Ok(Bytes::from(out))
}

#[cfg(test)]
mod tests;
