import 'package:flutter_test/flutter_test.dart';
import 'package:schplitt/features/receipts/domain/receipt_rules.dart';

List<int> bytes(String text) => text.codeUnits;

void main() {
  test('tells photos and PDFs by their first bytes', () {
    expect(receiptKindOf(bytes('%PDF-1.7\n')), ReceiptKind.pdf);
    expect(receiptKindOf([0xFF, 0xD8, 0xFF, 0xE0, 0, 0]), ReceiptKind.photo);
    expect(
      receiptKindOf([0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0]),
      ReceiptKind.photo,
    );
    expect(
      receiptKindOf(bytes('RIFF\x00\x00\x00\x00WEBPVP8 ')),
      ReceiptKind.photo,
    );
    expect(receiptKindOf(bytes('GIF89a')), ReceiptKind.photo);
    expect(receiptKindOf(bytes('\x00\x00\x00\x18ftypheic')), ReceiptKind.photo);
    expect(receiptKindOf(bytes('\x00\x00\x00\x18ftypmif1')), ReceiptKind.photo);
  });

  test('refuses everything else', () {
    for (final head in [
      <int>[],
      bytes('%PD'),
      bytes('PK\x03\x04'),
      bytes('\x00\x00\x00\x18ftypisom'),
      bytes('RIFF\x00\x00\x00\x00WAVE'),
      bytes('<html>'),
    ]) {
      expect(receiptKindOf(head), isNull, reason: '$head');
    }
  });
}
