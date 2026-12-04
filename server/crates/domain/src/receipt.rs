//! Receipts: photos or PDFs attached to an expense (ADR 0006). The domain
//! knows which kinds of files are receipts; storing them is the
//! infrastructure's job.

use std::fmt;

use uuid::Uuid;

use crate::expense::ExpenseId;
use crate::member::MemberId;

/// Identifies a receipt. IDs are UUID version 7; clients choose them, so
/// an upload sent again names the same receipt.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct ReceiptId(Uuid);

impl ReceiptId {
    #[must_use]
    pub const fn from_uuid(id: Uuid) -> Self {
        Self(id)
    }

    #[must_use]
    pub const fn as_uuid(self) -> Uuid {
        self.0
    }
}

impl fmt::Display for ReceiptId {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        self.0.fmt(f)
    }
}

/// The kinds of files a receipt may be.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Hash)]
pub enum ReceiptType {
    Jpeg,
    Png,
    /// HEIC photos, as iPhones take them.
    Heic,
    Pdf,
}

/// The ISO base media file format brands of HEIC images.
const HEIC_BRANDS: [&[u8; 4]; 6] = [b"heic", b"heix", b"heim", b"heis", b"hevc", b"hevx"];

/// General HEIF brands; such a file is HEIC if a compatible brand says so.
const HEIF_BRANDS: [&[u8; 4]; 2] = [b"mif1", b"msf1"];

impl ReceiptType {
    /// What the file is, judged by its first bytes, never by what a client
    /// claims; `None` if it is none of the kinds receipts may be.
    #[must_use]
    pub fn of(content: &[u8]) -> Option<Self> {
        if content.starts_with(&[0xFF, 0xD8, 0xFF]) {
            Some(Self::Jpeg)
        } else if content.starts_with(b"\x89PNG\r\n\x1A\n") {
            Some(Self::Png)
        } else if content.starts_with(b"%PDF-") {
            Some(Self::Pdf)
        } else if is_heic(content) {
            Some(Self::Heic)
        } else {
            None
        }
    }

    /// The media type, e.g. `image/jpeg`.
    #[must_use]
    pub const fn media_type(self) -> &'static str {
        match self {
            Self::Jpeg => "image/jpeg",
            Self::Png => "image/png",
            Self::Heic => "image/heic",
            Self::Pdf => "application/pdf",
        }
    }

    /// The kind with this media type.
    #[must_use]
    pub fn from_media_type(media_type: &str) -> Option<Self> {
        [Self::Jpeg, Self::Png, Self::Heic, Self::Pdf]
            .into_iter()
            .find(|kind| kind.media_type() == media_type)
    }

    /// The usual file name extension, without the dot.
    #[must_use]
    pub const fn extension(self) -> &'static str {
        match self {
            Self::Jpeg => "jpg",
            Self::Png => "png",
            Self::Heic => "heic",
            Self::Pdf => "pdf",
        }
    }
}

/// Whether the file starts with an `ftyp` box whose major brand is a HEIC
/// one, or a general HEIF one with a HEIC brand among the compatible ones.
fn is_heic(content: &[u8]) -> bool {
    if content.get(4..8) != Some(b"ftyp") {
        return false;
    }
    let is_heic_brand = |brand: &[u8]| HEIC_BRANDS.iter().any(|heic| brand == *heic);
    let Some(major) = content.get(8..12) else {
        return false;
    };
    if is_heic_brand(major) {
        return true;
    }
    if !HEIF_BRANDS.iter().any(|heif| major == *heif) {
        return false;
    }
    // The box's size, then type, major brand and minor version; the
    // compatible brands fill the rest of the box.
    let size = content.get(0..4).map_or(0, |size| {
        u32::from_be_bytes([size[0], size[1], size[2], size[3]])
    });
    let end = usize::try_from(size).unwrap_or(0).min(content.len());
    content.get(16..end).is_some_and(|brands| {
        brands
            .as_chunks::<4>()
            .0
            .iter()
            .any(|brand| is_heic_brand(brand))
    })
}

/// The SHA-256 hash of a receipt's content.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Hash)]
pub struct ContentHash(pub [u8; 32]);

impl fmt::Display for ContentHash {
    /// Lowercase hex.
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        self.0.iter().try_for_each(|byte| write!(f, "{byte:02x}"))
    }
}

/// A receipt of an expense; its content is stored apart.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct Receipt {
    pub id: ReceiptId,
    pub expense: ExpenseId,
    pub kind: ReceiptType,
    /// In bytes.
    pub size: u64,
    pub hash: ContentHash,
    /// The member who uploaded it, also after they left; `None` once their
    /// account is deleted.
    pub created_by: Option<MemberId>,
    pub version: i64,
}

impl Receipt {
    /// How many receipts an expense may have.
    pub const MAX_PER_EXPENSE: usize = 10;
}

#[cfg(test)]
mod tests;
