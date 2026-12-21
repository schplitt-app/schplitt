import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:schplitt/core/db/app_database.dart';
import 'package:schplitt/core/sync/mutation.dart';
import 'package:schplitt/core/sync/sync_store.dart';
import 'package:schplitt/features/categories/domain/categories.dart';
import 'package:schplitt_api/schplitt_api.dart';

/// The category a change was meant for is gone, deleted by a sync since
/// the page showed it.
class CategoryGoneException implements Exception {
  const CategoryGoneException();
}

/// Adds, renames and deletes a group's categories offline, and restores
/// built-in ones (ADR 0005, ADR 0007): each change goes into the outbox
/// and, in the same transaction, into the store as the server will have
/// it.
class CategoryWriter {
  CategoryWriter(this._db, this._store);

  final AppDatabase _db;
  final SyncStore _store;

  /// Adds a category with [icon], if the group can have icons, and
  /// returns its ID.
  Future<String> add(GroupRow group, String name, {String? icon}) =>
      _db.transaction(() async {
        final id = newId();
        final chosen = canChooseCategoryIcons(group) ? icon : null;
        await _store.enqueue(
          Mutation.addCategory(
            groupId: group.id,
            categoryId: id,
            category: AddCategoryRequest(
              (b) => b
                ..name = name
                ..icon = chosen,
            ),
          ),
        );
        await _db
            .into(_db.categories)
            .insert(
              CategoriesCompanion.insert(
                id: id,
                groupId: group.id,
                name: Value(name),
                icon: Value(chosen),
                createdBy: Value(group.me),
                // Something new has no version yet; the server gives it 1.
                version: 0,
              ),
            );
        return id;
      });

  /// Renames [category] and gives it [icon], if the group can have icons;
  /// without one it keeps its own. Throws [CategoryGoneException] if
  /// [category] is gone.
  Future<void> rename(
    GroupRow group,
    CategoryRow category,
    String name, {
    String? icon,
  }) => _db.transaction(() async {
    final chosen = canChooseCategoryIcons(group) ? icon : null;
    // The outbox moves it on as earlier changes are applied (ADR 0007).
    final version = await _version(group.id, category.id);
    await _store.enqueue(
      Mutation.renameCategory(
        groupId: group.id,
        categoryId: category.id,
        category: RenameCategoryRequest(
          (b) => b
            ..version = version
            ..name = name
            ..icon = chosen,
        ),
      ),
    );
    await (_db.update(_db.categories)
          ..where((c) => c.groupId.equals(group.id) & c.id.equals(category.id)))
        .write(
          CategoriesCompanion(
            name: Value(name),
            icon: chosen == null ? const Value.absent() : Value(chosen),
          ),
        );
  });

  /// Deletes [category]; its expenses keep no category, here at once and
  /// on the server with the deletion. Throws [CategoryGoneException] if
  /// [category] is gone already.
  Future<void> delete(GroupRow group, CategoryRow category) =>
      _db.transaction(() async {
        await _store.enqueue(
          Mutation.deleteCategory(
            groupId: group.id,
            categoryId: category.id,
            version: await _version(group.id, category.id),
          ),
        );
        await (_db.update(_db.expenses)..where(
              (e) =>
                  e.groupId.equals(group.id) & e.categoryId.equals(category.id),
            ))
            .write(const ExpensesCompanion(categoryId: Value(null)));
        await (_db.delete(_db.categories)..where(
              (c) => c.groupId.equals(group.id) & c.id.equals(category.id),
            ))
            .go();
      });

  /// Brings back the built-in [category] the group deleted; expenses that
  /// lost it stay without one. Does nothing if it is back already.
  Future<void> restore(GroupRow group, CategoryRow category) =>
      _db.transaction(() async {
        final restored = await _db
            .into(_db.categories)
            .insertReturningOrNull(category, mode: InsertMode.insertOrIgnore);
        if (restored == null) return;
        await _store.enqueue(
          Mutation.restoreCategory(groupId: group.id, categoryId: category.id),
        );
      });

  /// The version stored now; the page's copy may be older.
  Future<int> _version(String groupId, String id) async {
    final row =
        await (_db.select(_db.categories)
              ..where((c) => c.groupId.equals(groupId) & c.id.equals(id)))
            .getSingleOrNull();
    if (row == null) throw const CategoryGoneException();
    return row.version;
  }
}

final categoryWriterProvider = Provider<CategoryWriter>(
  (ref) =>
      CategoryWriter(ref.watch(databaseProvider), ref.watch(syncStoreProvider)),
);
