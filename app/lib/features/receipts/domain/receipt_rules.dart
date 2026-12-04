// What makes a file a receipt (ADR 0006); the server checks again.

/// The server's default limit (`RECEIPT_MAX_BYTES`).
const int receiptMaxBytes = 10 * 1024 * 1024;

/// Receipts per expense, as the server allows.
const receiptsPerExpense = 10;

/// Photos are made smaller until their shorter edge has at most this many
/// pixels: a 4:3 photo becomes 2560 × 1920, as in the web app.
const photoShortEdge = 1920;

/// JPEG quality of photos made smaller.
const photoQuality = 85;

/// What a picked file is, by its first bytes, never by its name.
enum ReceiptKind {
  /// Becomes a smaller JPEG without its metadata before uploading.
  photo,

  /// Goes as it is.
  pdf,
}

/// The kind of a file starting with [head], or `null` if it is neither a
/// photo the app can read nor a PDF. 12 bytes are enough.
ReceiptKind? receiptKindOf(List<int> head) {
  bool startsWith(List<int> prefix, [int at = 0]) {
    if (head.length < at + prefix.length) return false;
    for (var i = 0; i < prefix.length; i++) {
      if (head[at + i] != prefix[i]) return false;
    }
    return true;
  }

  List<int> ascii(String text) => text.codeUnits;

  if (startsWith(ascii('%PDF-'))) return ReceiptKind.pdf;
  if (startsWith(const [0xFF, 0xD8, 0xFF]) ||
      startsWith(const [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A]) ||
      startsWith(ascii('GIF8')) ||
      (startsWith(ascii('RIFF')) && startsWith(ascii('WEBP'), 8))) {
    return ReceiptKind.photo;
  }
  // HEIC and HEIF, as iPhones and many Android phones take photos.
  if (startsWith(ascii('ftyp'), 4) && head.length >= 12) {
    final brand = String.fromCharCodes(head.sublist(8, 12));
    const heif = {
      'heic',
      'heix',
      'hevc',
      'hevx',
      'heim',
      'heis',
      'mif1',
      'msf1',
    };
    if (heif.contains(brand)) return ReceiptKind.photo;
  }
  return null;
}
