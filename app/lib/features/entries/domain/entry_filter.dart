import 'package:flutter/foundation.dart';
import 'package:schplitt/features/categories/domain/category_filter.dart';
import 'package:schplitt/features/entries/data/entries_repository.dart';

/// Longest search text, as the server takes it (ADR 0006).
const searchMax = 100;

/// Which entries the group's list shows: the filters of the web app
/// (ADR 0006), applied on the device to the stored entries, so they work
/// offline (ADR 0006).
@immutable
class EntryFilter {
  const EntryFilter({
    this.text = '',
    this.category = const AnyCategory(),
    this.member,
    this.from,
    this.to,
  });

  /// Text an expense's title or note, or a payment's note, contains,
  /// ignoring case; trimmed, and nothing left means no search. Like the
  /// server, ß does not match "ss". Unlike it, the text is not composed to
  /// NFC first; keyboards type composed letters anyway.
  final String text;

  /// A category, also none, leaves payments out, as they have none.
  final CategoryFilter category;

  /// Expenses the member paid or shares in, payments they sent or
  /// received.
  final String? member;

  /// ISO days, both included; `null` leaves that side open.
  final String? from;
  final String? to;

  String get _search => text.trim().toLowerCase();

  /// How many filters besides the search are set; a period counts once.
  int get others => [
    category is! AnyCategory,
    member != null,
    from != null || to != null,
  ].where((set) => set).length;

  /// Whether the list may leave entries out.
  bool get narrows => others > 0 || _search.isNotEmpty;

  /// The entries that match, in their order.
  List<Entry> apply(List<Entry> entries) {
    if (!narrows) return entries;
    final search = _search;
    return [
      for (final entry in entries)
        if (_matches(entry, search)) entry,
    ];
  }

  bool _matches(Entry entry, String search) {
    final day = entry.date;
    if (from case final from? when day.compareTo(from) < 0) return false;
    if (to case final to? when day.compareTo(to) > 0) return false;
    bool contains(String? text) =>
        text != null && text.toLowerCase().contains(search);
    switch (entry) {
      case ExpenseEntry(:final expense, :final shares):
        if (!category.matches(expense.categoryId)) return false;
        if (member case final member?
            when !entry.paidBy(member) &&
                !shares.any((share) => share.memberId == member)) {
          return false;
        }
        return search.isEmpty ||
            contains(expense.title) ||
            contains(expense.note);
      case PaymentEntry(:final payment):
        if (category is! AnyCategory) return false;
        if (member case final member?
            when payment.fromMemberId != member &&
                payment.toMemberId != member) {
          return false;
        }
        return search.isEmpty || contains(payment.note);
    }
  }

  EntryFilter copyWith({
    String? text,
    CategoryFilter? category,
    String? Function()? member,
    String? Function()? from,
    String? Function()? to,
  }) => EntryFilter(
    text: text ?? this.text,
    category: category ?? this.category,
    member: member == null ? this.member : member(),
    from: from == null ? this.from : from(),
    to: to == null ? this.to : to(),
  );

  @override
  bool operator ==(Object other) =>
      other is EntryFilter &&
      other.text == text &&
      other.category == category &&
      other.member == member &&
      other.from == from &&
      other.to == to;

  @override
  int get hashCode => Object.hash(text, category, member, from, to);
}
