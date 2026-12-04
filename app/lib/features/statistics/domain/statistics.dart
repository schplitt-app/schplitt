import 'package:flutter/foundation.dart';
import 'package:schplitt/features/categories/domain/category_filter.dart';
import 'package:schplitt/features/entries/data/entries_repository.dart';
import 'package:schplitt/features/entries/domain/rates.dart';

/// What the statistics count (ADR 0006).
@immutable
class StatisticsFilter {
  const StatisticsFilter({
    this.from,
    this.to,
    this.category = const AnyCategory(),
    this.member,
  });

  /// ISO days, both included; `null` leaves that side open.
  final String? from;
  final String? to;
  final CategoryFilter category;

  /// Counts only this member's shares and what they paid.
  final String? member;

  /// Whether fewer expenses count; choosing a member only changes what
  /// counts of them.
  bool get narrows => from != null || to != null || category is! AnyCategory;

  StatisticsFilter copyWith({
    String? Function()? from,
    String? Function()? to,
    CategoryFilter? category,
    String? Function()? member,
  }) => StatisticsFilter(
    from: from == null ? this.from : from(),
    to: to == null ? this.to : to(),
    category: category ?? this.category,
    member: member == null ? this.member : member(),
  );

  @override
  bool operator ==(Object other) =>
      other is StatisticsFilter &&
      other.from == from &&
      other.to == to &&
      other.category == category &&
      other.member == member;

  @override
  int get hashCode => Object.hash(from, to, category, member);
}

/// A category's sum; [categoryId] `null` for expenses without one.
@immutable
class CategorySum {
  const CategorySum(this.categoryId, this.amount);

  final String? categoryId;
  final int amount;

  @override
  bool operator ==(Object other) =>
      other is CategorySum &&
      other.categoryId == categoryId &&
      other.amount == amount;

  @override
  int get hashCode => Object.hash(categoryId, amount);

  @override
  String toString() => 'CategorySum($categoryId, $amount)';
}

/// A calendar month's sum, `2026-11`, split by category.
@immutable
class MonthSum {
  const MonthSum(this.month, this.amount, this.categories);

  final String month;
  final int amount;
  final List<CategorySum> categories;

  @override
  bool operator ==(Object other) =>
      other is MonthSum &&
      other.month == month &&
      other.amount == amount &&
      listEquals(other.categories, categories);

  @override
  int get hashCode => Object.hash(month, amount, Object.hashAll(categories));

  @override
  String toString() => 'MonthSum($month, $amount, $categories)';
}

/// What a member paid and what their part was.
@immutable
class MemberSum {
  const MemberSum(this.memberId, {required this.paid, required this.share});

  final String memberId;
  final int paid;
  final int share;

  @override
  bool operator ==(Object other) =>
      other is MemberSum &&
      other.memberId == memberId &&
      other.paid == paid &&
      other.share == share;

  @override
  int get hashCode => Object.hash(memberId, paid, share);

  @override
  String toString() => 'MemberSum($memberId, paid: $paid, share: $share)';
}

/// Where a group's money went, in minor units of its base currency
/// (ADR 0006), added up on the device as the server does it, so it works
/// offline (ADR 0006).
@immutable
class Statistics {
  const Statistics._({
    required this.total,
    required this.categories,
    required this.months,
    required this.members,
    required this.estimated,
  });

  /// Adds up the expenses among [entries] that [filter] counts; payments
  /// are not spending. The sums come from the shares in the base currency:
  /// all of them, or only the filter's member's.
  factory Statistics.of(List<Entry> entries, StatisticsFilter filter) {
    final member = filter.member;
    // month → category → amount, and member → (paid, share).
    final byMonth = <String, Map<String?, int>>{};
    final byMember = <String, (int, int)>{};
    var estimated = false;

    void addMember(String id, {int paid = 0, int share = 0}) {
      final (p, s) = byMember[id] ?? (0, 0);
      byMember[id] = (p + paid, s + share);
    }

    for (final entry in entries) {
      if (entry is! ExpenseEntry) continue;
      final expense = entry.expense;
      final day = expense.spentOn;
      if (filter.from case final from? when day.compareTo(from) < 0) continue;
      if (filter.to case final to? when day.compareTo(to) > 0) continue;
      final category = expense.categoryId;
      if (!filter.category.matches(category)) continue;

      estimated |= expense.rateSource == RateOrigin.estimate.name;
      for (final payer in entry.payers) {
        if (member != null && payer.memberId != member) continue;
        addMember(payer.memberId, paid: payer.baseAmount);
      }
      final month = day.substring(0, 7);
      for (final share in entry.shares) {
        if (member != null && share.memberId != member) continue;
        final sums = byMonth.putIfAbsent(month, () => {});
        sums[category] = (sums[category] ?? 0) + share.baseAmount;
        addMember(share.memberId, share: share.baseAmount);
      }
    }

    final byCategory = <String?, int>{};
    for (final sums in byMonth.values) {
      for (final MapEntry(:key, :value) in sums.entries) {
        byCategory[key] = (byCategory[key] ?? 0) + value;
      }
    }
    final total = byCategory.values.fold(0, (sum, amount) => sum + amount);
    final categories = [
      for (final MapEntry(:key, :value) in byCategory.entries)
        if (value != 0) CategorySum(key, value),
    ]..sort(_largestFirst);
    final rank = {
      for (final (index, sum) in categories.indexed) sum.categoryId: index,
    };

    final months = <MonthSum>[];
    for (final month in byMonth.keys.toList()..sort()) {
      final sums = [
        for (final MapEntry(:key, :value) in byMonth[month]!.entries)
          if (value != 0) CategorySum(key, value),
      ]..sort((a, b) => rank[a.categoryId]!.compareTo(rank[b.categoryId]!));
      final amount = sums.fold(0, (sum, c) => sum + c.amount);
      if (amount != 0) months.add(MonthSum(month, amount, sums));
    }

    final members = [
      for (final MapEntry(:key, value: (paid, share)) in byMember.entries)
        if (paid != 0 || share != 0) MemberSum(key, paid: paid, share: share),
    ]..sort((a, b) => a.memberId.compareTo(b.memberId));

    return Statistics._(
      total: total,
      categories: List.unmodifiable(categories),
      months: List.unmodifiable(months),
      members: List.unmodifiable(members),
      estimated: estimated,
    );
  }

  final int total;

  /// Largest first; equal sums by category ID, then those without one.
  final List<CategorySum> categories;

  /// Oldest first, only months with spending; each lists its categories in
  /// the order of [categories].
  final List<MonthSum> months;

  /// By member ID.
  final List<MemberSum> members;

  /// Whether amounts estimated offline count in (ADR 0005).
  final bool estimated;

  /// The server's order: the larger sum first, then by category ID with
  /// expenses without one last.
  static int _largestFirst(CategorySum a, CategorySum b) {
    final bySum = b.amount.compareTo(a.amount);
    if (bySum != 0) return bySum;
    return switch ((a.categoryId, b.categoryId)) {
      (null, null) => 0,
      (null, _) => 1,
      (_, null) => -1,
      (final x?, final y?) => x.compareTo(y),
    };
  }
}
