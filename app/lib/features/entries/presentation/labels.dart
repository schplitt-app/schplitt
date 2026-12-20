import 'package:material_ui/material_ui.dart';
import 'package:schplitt/core/db/app_database.dart';
import 'package:schplitt/l10n/app_localizations.dart';

/// Built-in categories (ADR 0005) with their icon; keys this version does
/// not know show as `other`.
IconData categoryIcon(CategoryRow? category) => switch (category?.key) {
  null when category == null => Icons.label_off_outlined,
  null => Icons.label_outline,
  'groceries' => Icons.shopping_basket_outlined,
  'restaurants' => Icons.restaurant_outlined,
  'transport' => Icons.directions_bus_outlined,
  'accommodation' => Icons.hotel_outlined,
  'activities' => Icons.local_activity_outlined,
  'shopping' => Icons.shopping_bag_outlined,
  'household' => Icons.home_outlined,
  'rent' => Icons.key_outlined,
  'utilities' => Icons.bolt_outlined,
  'health' => Icons.medical_services_outlined,
  'gifts' => Icons.card_giftcard_outlined,
  _ => Icons.category_outlined,
};

/// The built-in categories' keys in the order forms list them.
const builtInCategoryOrder = [
  'groceries',
  'restaurants',
  'transport',
  'accommodation',
  'activities',
  'shopping',
  'household',
  'rent',
  'utilities',
  'health',
  'gifts',
  'other',
];

/// [categories] as forms list them: built-in ones in their order, then
/// the group's own by name.
List<CategoryRow> sortedCategories(
  AppLocalizations l10n,
  Iterable<CategoryRow> categories,
) {
  int rank(CategoryRow category) => switch (category.key) {
    final key? => switch (builtInCategoryOrder.indexOf(key)) {
      -1 => builtInCategoryOrder.length,
      final index => index,
    },
    null => builtInCategoryOrder.length + 1,
  };
  return categories.toList()..sort((a, b) {
    final byRank = rank(a).compareTo(rank(b));
    return byRank != 0
        ? byRank
        : categoryName(
            l10n,
            a,
          ).toLowerCase().compareTo(categoryName(l10n, b).toLowerCase());
  });
}

/// The category's name in the user's language.
String categoryName(AppLocalizations l10n, CategoryRow? category) {
  if (category == null) return l10n.categoryNone;
  return switch (category.key) {
    null => category.name ?? '',
    final key => builtInCategoryName(l10n, key),
  };
}

/// A built-in category's name in the user's language.
String builtInCategoryName(AppLocalizations l10n, String key) => switch (key) {
  'groceries' => l10n.categoryGroceries,
  'restaurants' => l10n.categoryRestaurants,
  'transport' => l10n.categoryTransport,
  'accommodation' => l10n.categoryAccommodation,
  'activities' => l10n.categoryActivities,
  'shopping' => l10n.categoryShopping,
  'household' => l10n.categoryHousehold,
  'rent' => l10n.categoryRent,
  'utilities' => l10n.categoryUtilities,
  'health' => l10n.categoryHealth,
  'gifts' => l10n.categoryGifts,
  _ => l10n.categoryOther,
};

/// Names members as the user sees them: "Du" for the user, "(ausgetreten)"
/// after those who left.
class MemberNames {
  MemberNames(this._l10n, Iterable<MemberRow> members, {required this.me})
    : _members = {for (final member in members) member.id: member};

  final AppLocalizations _l10n;
  final Map<String, MemberRow> _members;

  /// The user's own member.
  final String me;

  /// The name, never "Du".
  String name(String id) {
    final member = _members[id];
    if (member == null) return '?';
    return member.removed
        ? _l10n.memberRemoved(member.displayName)
        : member.displayName;
  }

  /// "Du" for the user, otherwise the name.
  String who(String id) => id == me ? _l10n.memberYou : name(id);
}
