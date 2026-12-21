import 'package:schplitt/core/db/app_database.dart';
import 'package:schplitt/core/db/bundled.dart';
import 'package:schplitt/core/format/names.dart';
import 'package:schplitt/features/members/domain/access.dart';

/// Longest name of a group's own category, as the server accepts it
/// (ADR 0005).
const categoryNameMax = 50;

/// Whether the server takes [input] as a category name.
bool isValidCategoryName(String input) =>
    isValidName(input, max: categoryNameMax);

/// Whether another category than [except] has [name], ignoring case.
/// The server's unique index decides in the end: it also composes names
/// to NFC first, which this does not. It spares the user a refusal in
/// almost all cases.
bool isCategoryNameTaken(
  Iterable<CategoryRow> categories,
  String name, {
  String? except,
}) {
  final wanted = name.trim().toLowerCase();
  return categories.any(
    (category) =>
        category.id != except && category.name?.toLowerCase() == wanted,
  );
}

/// Renaming and deleting a category of the group's own (ADR 0005):
/// admins, whoever added it, and everyone while members may edit all
/// entries. Nobody renames built-in ones; see
/// [canChangeBuiltInCategories].
bool canChangeCategory(GroupRow group, CategoryRow category) {
  if (category.key != null) return false;
  return Access.of(group).isOwner ||
      group.membersCanEditAllEntries ||
      category.createdBy == group.me;
}

/// Deleting and restoring built-in categories (ADR 0005): admins, and
/// everyone while members may edit all entries, once the server knows
/// how. Local groups need no server.
bool canChangeBuiltInCategories(GroupRow group) =>
    (group.local || group.builtInCategoriesDeletable) &&
    (Access.of(group).isOwner || group.membersCanEditAllEntries);

/// The built-in categories missing in [categories], as rows to show: the
/// group deleted them.
List<CategoryRow> deletedBuiltInCategories(
  GroupRow group,
  Iterable<CategoryRow> categories,
) {
  final ids = {for (final category in categories) category.id};
  return [
    for (final MapEntry(:key, value: id) in builtInCategoryIds.entries)
      if (!ids.contains(id)) builtInCategory(group.id, key, id),
  ];
}

/// A built-in category as the server lists it; it only has version 1.
CategoryRow builtInCategory(String groupId, String key, String id) =>
    CategoryRow(id: id, groupId: groupId, key: key, version: 1);

/// Whether categories of [group] can have an icon: the server takes them
/// where it takes deleting built-in ones.
bool canChooseCategoryIcons(GroupRow group) =>
    group.local || group.builtInCategoriesDeletable;
