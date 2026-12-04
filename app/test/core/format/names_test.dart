import 'package:flutter_test/flutter_test.dart';
import 'package:schplitt/core/format/names.dart';

// The server's rules for names (domain/src/name.rs).
void main() {
  test('takes 1 to 100 characters after trimming', () {
    expect(isValidName('Carla'), isTrue);
    expect(isValidName('  Carla  '), isTrue);
    expect(isValidName('   '), isFalse);
    expect(isValidName('a' * 100), isTrue);
    expect(isValidName('a' * 101), isFalse);
  });

  test('counts characters as the server does, not as graphemes', () {
    // One family emoji: one grapheme, five scalar values.
    const family = '\u{1F468}\u200D\u{1F469}\u200D\u{1F467}';
    expect(isValidName(family), isTrue);
    expect(isValidName(family * 20), isTrue);
    expect(isValidName(family * 21), isFalse);
  });

  test('refuses characters that are not shown', () {
    for (final invisible in [
      '\u200B',
      '\u202E',
      '\u00AD',
      '\u0007',
      '\uFEFF',
    ]) {
      expect(isValidName('Car${invisible}la'), isFalse, reason: invisible);
    }
    // Joiners stay allowed for emoji and scripts such as Persian.
    expect(isValidName('Car\u200Cla'), isTrue);
  });
}
