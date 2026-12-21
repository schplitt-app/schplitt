import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:schplitt/core/db/app_database.dart';
import 'package:schplitt/core/sync/mutation.dart';
import 'package:schplitt/core/sync/sync_store.dart';
import 'package:schplitt/features/categories/data/category_writer.dart';
import 'package:schplitt/features/categories/domain/categories.dart';
import 'package:schplitt_api/schplitt_api.dart';

import '../../helpers/sync_fixtures.dart';

void main() {
  late AppDatabase db;
  late SyncStore store;
  late CategoryWriter writer;
  final skiPass = uuid(50);
  final lunch = uuid(60);

  Map<String, Object?> skiPassJson({String createdBy = '', int version = 3}) =>
      {
        'id': skiPass,
        'name': 'Skipass',
        'createdBy': createdBy.isEmpty ? bruno : createdBy,
        'version': version,
      };

  setUp(() async {
    db = memoryDatabase();
    store = SyncStore(db);
    writer = CategoryWriter(db, store);
    await store.applyPull(
      pullOf(
        pullJson(
          complete: true,
          categories: [skiPassJson()],
          expenses: [expenseJson(lunch, categoryId: skiPass)],
        ),
      ),
    );
  });
  tearDown(() => db.close());

  Future<GroupRow> rom() => db.select(db.groups).getSingle();
  Future<CategoryRow?> category(String id) => (db.select(
    db.categories,
  )..where((c) => c.id.equals(id))).getSingleOrNull();
  Future<List<Mutation>> queued() async => [
    for (final row in await store.nextBatch(10)) Mutation.fromJson(row.body),
  ];

  test('adds a category offline and keeps it through a pull', () async {
    final id = await writer.add(await rom(), 'Putzmittel');

    final row = (await category(id))!;
    expect(row.name, 'Putzmittel');
    expect(row.createdBy, alice);
    final mutation = (await queued()).single;
    expect(mutation.type, MutationType.addCategory);
    expect(mutation.entityId, id);
    expect(mutation.request, {'name': 'Putzmittel'});

    await store.applyPull(pullOf(pullJson(categories: [skiPassJson()])));
    expect((await category(id))?.name, 'Putzmittel');
  });

  test('icons go along only where the server takes them', () async {
    final old = await rom();
    final id = await writer.add(old, 'Putzmittel', icon: 'cleaning');
    expect((await category(id))!.icon, isNull);
    final modern = old.copyWith(categoryIcons: true);
    await writer.rename(
      modern,
      (await category(id))!,
      'Putzzeug',
      icon: 'tools',
    );
    // Renamed without one, it keeps it.
    await writer.rename(modern, (await category(id))!, 'Putzsachen');

    expect((await category(id))!.icon, 'tools');
    final [added, renamed, again] = await db.select(db.outbox).get();
    expect(Mutation.fromJson(added.body).request, {'name': 'Putzmittel'});
    expect(Mutation.fromJson(renamed.body).request?['icon'], 'tools');
    expect(Mutation.fromJson(again.body).request?.containsKey('icon'), isFalse);
  });

  test('renames based on the stored version', () async {
    final stale = (await category(skiPass))!.copyWith(version: 1);

    await writer.rename(await rom(), stale, 'Liftpass');

    expect((await category(skiPass))!.name, 'Liftpass');
    final mutation = (await queued()).single;
    expect(mutation.type, MutationType.renameCategory);
    expect(mutation.request, {'version': 3, 'name': 'Liftpass'});
  });

  test('deletes a category and takes it off its expenses', () async {
    await writer.delete(await rom(), (await category(skiPass))!);

    expect(await category(skiPass), isNull);
    final expense = await db.select(db.expenses).getSingle();
    expect(expense.categoryId, isNull);
    final mutation = (await queued()).single;
    expect(mutation.type, MutationType.deleteCategory);
    expect(mutation.version, 3);
  });

  test('keeps a deleted category off its expenses until it is sent', () async {
    await writer.delete(await rom(), (await category(skiPass))!);

    // A pull from before the deletion still has the category.
    await store.applyPull(
      pullOf(
        pullJson(
          categories: [skiPassJson()],
          expenses: [expenseJson(lunch, categoryId: skiPass, version: 2)],
        ),
      ),
    );

    expect(await category(skiPass), isNull);
    final expense = await db.select(db.expenses).getSingle();
    expect(expense.version, 2);
    expect(expense.categoryId, isNull);
  });

  test('refuses to change a category a sync deleted', () async {
    final row = (await category(skiPass))!;
    await store.applyPull(pullOf(pullJson(complete: true)));

    await expectLater(
      writer.rename(await rom(), row, 'Liftpass'),
      throwsA(isA<CategoryGoneException>()),
    );
    expect(await queued(), isEmpty);
  });

  test('changes to its expenses move on with the deletion', () async {
    Future<void> edit(String title) async {
      final row = await db.select(db.expenses).getSingle();
      await store.enqueue(
        Mutation.updateExpense(
          groupId: groupId,
          expenseId: lunch,
          expense: UpdateExpenseRequest(
            (b) => b
              ..version = row.version
              ..title = title
              ..spentOn = Date(2026, 11, 14)
              ..amount = 4000
              ..currency = 'EUR'
              ..splitMethod = SplitMethod.equal,
          ),
        ),
      );
    }

    await edit('Pizza');
    await writer.delete(await rom(), (await category(skiPass))!);
    await edit('Pasta');
    await edit('Salat');

    final sent = <(String, int?)>[];
    for (
      var batch = await store.nextBatch(10);
      batch.isNotEmpty;
      batch = await store.nextBatch(10)
    ) {
      for (final row in batch) {
        sent.add((row.type, Mutation.fromJson(row.body).version));
      }
      await store.settle(batch, {
        for (final row in batch) row.mutationId: const Applied(),
      });
    }
    // The server gives the expense version 2 with the first edit and 3
    // when it loses its category.
    expect(sent, [
      ('updateExpense', 1),
      ('deleteCategory', 3),
      ('updateExpense', 3),
      ('updateExpense', 4),
    ]);
  });

  group('rules', () {
    test(
      'let admins, the creator and, with the switch, everyone change it',
      () async {
        final owner = await rom();
        final member = owner.copyWith(myRole: 'member');
        final byBruno = (await category(skiPass))!;
        final byAlice = byBruno.copyWith(createdBy: Value(alice));

        expect(canChangeCategory(owner, byBruno), isTrue);
        expect(canChangeCategory(member, byBruno), isFalse);
        expect(canChangeCategory(member, byAlice), isTrue);
        expect(
          canChangeCategory(
            member.copyWith(membersCanEditAllEntries: true),
            byBruno,
          ),
          isTrue,
        );
        final builtIn = byBruno.copyWith(key: const Value('groceries'));
        expect(canChangeCategory(owner, builtIn), isFalse);
      },
    );

    test('check names as the server does', () async {
      final categories = [(await category(skiPass))!];
      expect(isValidCategoryName(' ${'a' * 50} '), isTrue);
      expect(isValidCategoryName('a' * 51), isFalse);
      expect(isValidCategoryName('  '), isFalse);
      expect(isCategoryNameTaken(categories, ' SKIPASS '), isTrue);
      expect(
        isCategoryNameTaken(categories, 'skipass', except: skiPass),
        isFalse,
      );
      expect(isCategoryNameTaken(categories, 'Liftpass'), isFalse);
    });
  });
}
