// Names people type and other members see: group names and placeholder
// names, checked as the server's `Name::parse` checks them.

/// Longest name the server accepts, in Unicode scalar values.
const nameMax = 100;

/// Whether the server takes [input] as a name: 1 to [max] characters
/// after trimming, none of them invisible. The server composes names to
/// NFC before counting; counting without composing is stricter, which
/// only matters for decomposed input right at the limit.
bool isValidName(String input, {int max = nameMax}) {
  final name = input.trim();
  if (name.isEmpty || name.runes.length > max) return false;
  return !name.runes.any(_isInvisible);
}

/// Control characters and the format characters that are not shown
/// (bidirectional marks, zero-width spaces, word joiners and the like),
/// as on the server. Zero-width joiner and non-joiner stay allowed, for
/// emoji sequences and scripts such as Persian.
bool _isInvisible(int c) =>
    c <= 0x1F ||
    (c >= 0x7F && c <= 0x9F) ||
    c == 0x00AD ||
    c == 0x061C ||
    c == 0x180E ||
    c == 0x200B ||
    (c >= 0x200E && c <= 0x200F) ||
    (c >= 0x2028 && c <= 0x202E) ||
    (c >= 0x2060 && c <= 0x206F) ||
    c == 0xFEFF ||
    (c >= 0xFFF9 && c <= 0xFFFB);
