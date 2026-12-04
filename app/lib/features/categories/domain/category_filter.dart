import 'package:flutter/foundation.dart';

/// Which expenses count by their category: in the statistics and in the
/// list of entries, as the server filters them (ADR 0006).
@immutable
sealed class CategoryFilter {
  const CategoryFilter();

  /// Whether an expense with [categoryId] (`null` for none) counts.
  bool matches(String? categoryId) => switch (this) {
    AnyCategory() => true,
    NoCategory() => categoryId == null,
    OneCategory(:final id) => categoryId == id,
  };
}

/// Every expense.
class AnyCategory extends CategoryFilter {
  const AnyCategory();

  @override
  bool operator ==(Object other) => other is AnyCategory;

  @override
  int get hashCode => 0;
}

/// Expenses without a category.
class NoCategory extends CategoryFilter {
  const NoCategory();

  @override
  bool operator ==(Object other) => other is NoCategory;

  @override
  int get hashCode => 1;
}

/// Expenses of one category.
class OneCategory extends CategoryFilter {
  const OneCategory(this.id);

  final String id;

  @override
  bool operator ==(Object other) => other is OneCategory && other.id == id;

  @override
  int get hashCode => id.hashCode;
}
