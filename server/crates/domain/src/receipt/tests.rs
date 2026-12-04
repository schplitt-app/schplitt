//! Unit tests for receipts.

use super::*;

#[test]
fn recognises_receipts_by_their_first_bytes() {
    let heic = b"\0\0\0\x18ftypheic\0\0\0\0mif1heic";
    let heif_with_heic = b"\0\0\0\x18ftypmif1\0\0\0\0mif1heic";
    let heif_without = b"\0\0\0\x18ftypmif1\0\0\0\0mif1avif";
    // The brand after the box does not count.
    let heic_after_box = b"\0\0\0\x14ftypmif1\0\0\0\0mif1heic";
    let cases: [(&[u8], Option<ReceiptType>); 10] = [
        (b"\xFF\xD8\xFF\xE0\0\x10JFIF", Some(ReceiptType::Jpeg)),
        (b"\x89PNG\r\n\x1A\n\0\0\0\rIHDR", Some(ReceiptType::Png)),
        (b"%PDF-1.7\n", Some(ReceiptType::Pdf)),
        (heic, Some(ReceiptType::Heic)),
        (heif_with_heic, Some(ReceiptType::Heic)),
        (heif_without, None),
        (heic_after_box, None),
        // AVIF shares the container but is no receipt type.
        (b"\0\0\0\x1CftypavifX", None),
        (b"<svg xmlns=\"http://www.w3.org/2000/svg\"/>", None),
        (b"", None),
    ];
    for (content, kind) in cases {
        assert_eq!(ReceiptType::of(content), kind, "{content:?}");
    }
}

#[test]
fn media_types_round_trip() {
    for kind in [
        ReceiptType::Jpeg,
        ReceiptType::Png,
        ReceiptType::Heic,
        ReceiptType::Pdf,
    ] {
        assert_eq!(ReceiptType::from_media_type(kind.media_type()), Some(kind));
    }
    assert_eq!(ReceiptType::from_media_type("text/html"), None);
}

#[test]
fn hashes_show_as_lowercase_hex() {
    let mut bytes = [0; 32];
    bytes[0] = 0xAB;
    bytes[31] = 0x01;
    let hex = ContentHash(bytes).to_string();
    assert_eq!(hex.len(), 64);
    assert!(hex.starts_with("ab00"));
    assert!(hex.ends_with("01"));
}
