import 'package:schplitt/core/db/app_database.dart';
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
/// entries. Nobody changes built-in ones.
bool canChangeCategory(GroupRow group, CategoryRow category) {
  if (category.key != null) return false;
  return Access.of(group).isOwner ||
      group.membersCanEditAllEntries ||
      category.createdBy == group.me;
}
