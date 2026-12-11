// What makes a file a receipt (ADR 0006); the server checks again.

import 'package:flutter/foundation.dart';

/// The server's default limit (`RECEIPT_MAX_BYTES`).
const int receiptMaxBytes = 10 * 1024 * 1024;

/// Receipts per expense, as the server allows by default.
const receiptsPerExpense = 10;

/// The server's limits for receipts, as the last sync brought them
/// (`/receipt-limits`); its defaults until then, or from servers before
/// 0.1.0-rc.10.
@immutable
class ReceiptLimits {
  const ReceiptLimits({
    this.maxBytes = receiptMaxBytes,
    this.perExpense = receiptsPerExpense,
  });

  /// The largest file the server takes.
  final int maxBytes;

  /// Most receipts of one expense.
  final int perExpense;

  @override
  bool operator ==(Object other) =>
      other is ReceiptLimits &&
      other.maxBytes == maxBytes &&
      other.perExpense == perExpense;

  @override
  int get hashCode => Object.hash(maxBytes, perExpense);
}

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
