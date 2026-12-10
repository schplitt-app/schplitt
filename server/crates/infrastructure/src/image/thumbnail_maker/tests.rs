//! Unit tests for drawing thumbnails.

use image::{GenericImageView, ImageFormat, RgbImage};

use super::*;

fn encoded(width: u32, height: u32, format: ImageFormat) -> Bytes {
    let picture = RgbImage::from_fn(width, height, |x, y| {
        image::Rgb([
            u8::try_from(x % 256).unwrap(),
            u8::try_from(y % 256).unwrap(),
            0,
        ])
    });
    let mut out = Cursor::new(Vec::new());
    picture.write_to(&mut out, format).unwrap();
    Bytes::from(out.into_inner())
}

async fn size_of_thumbnail(kind: ReceiptType, content: Bytes) -> (u32, u32) {
    let thumbnail = ImageThumbnailMaker::default()
        .make(kind, content)
        .await
        .unwrap();
    let decoded = image::load_from_memory_with_format(&thumbnail, ImageFormat::Jpeg).unwrap();
    decoded.dimensions()
}

#[tokio::test]
async fn scales_photos_down_keeping_their_shape() {
    assert_eq!(
        size_of_thumbnail(ReceiptType::Png, encoded(1000, 500, ImageFormat::Png)).await,
        (256, 128)
    );
    assert_eq!(
        size_of_thumbnail(ReceiptType::Jpeg, encoded(300, 900, ImageFormat::Jpeg)).await,
        (85, 256)
    );
}

#[tokio::test]
async fn small_pictures_stay_small() {
    assert_eq!(
        size_of_thumbnail(ReceiptType::Png, encoded(40, 30, ImageFormat::Png)).await,
        (40, 30)
    );
}

#[tokio::test]
async fn draws_nothing_for_other_kinds_or_broken_files() {
    let maker = ImageThumbnailMaker::default();
    let png = encoded(10, 10, ImageFormat::Png);
    assert_eq!(maker.make(ReceiptType::Heic, png.clone()).await, None);
    assert_eq!(maker.make(ReceiptType::Pdf, png).await, None);
    let broken = Bytes::from_static(b"\xFF\xD8\xFF\xE0not really a jpeg");
    assert_eq!(maker.make(ReceiptType::Jpeg, broken).await, None);
}

#[tokio::test]
async fn refuses_a_header_that_claims_a_huge_picture() {
    // A PNG header that claims 30000 × 30000 pixels: 3.6 GB once decoded.
    // Its checksum no longer fits either; either way nothing is drawn.
    let mut header = encoded(1, 1, ImageFormat::Png).to_vec();
    header[16..20].copy_from_slice(&30_000_u32.to_be_bytes());
    header[20..24].copy_from_slice(&30_000_u32.to_be_bytes());
    assert_eq!(
        ImageThumbnailMaker::default()
            .make(ReceiptType::Png, Bytes::from(header))
            .await,
        None
    );
}
