import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:schplitt/core/db/app_database.dart';
import 'package:schplitt/core/sync/sync_store.dart';
import 'package:schplitt/features/entries/data/entries_repository.dart';

import '../../helpers/sync_fixtures.dart';

void main() {
  late AppDatabase db;
  late SyncStore store;

  setUp(() {
    db = memoryDatabase();
    store = SyncStore(db);
  });
  tearDown(() => db.close());

  Future<void> pull(String group, List<Map<String, Object?>> expenses) =>
      store.applyPull(
        pullOf(
          pullJson(
            group: groupJson(id: group),
            expenses: expenses,
            complete: true,
          ),
        ),
      );

  test("a group's list reloads only when its own entries change", () async {
    final other = uuid(102);
    await pull(groupId, [expenseJson(uuid(10))]);
    await pull(other, []);
    final lists = <List<Entry>>[];
    final subscription = EntriesRepository(
      db,
    ).watch(groupId).listen(lists.add);
    addTearDown(subscription.cancel);
    await pumpEventQueue();
    expect(lists, hasLength(1));

    await pull(other, [expenseJson(uuid(11))]);
    await pumpEventQueue();
    expect(lists, hasLength(1));

    await pull(groupId, [expenseJson(uuid(10)), expenseJson(uuid(12))]);
    await pumpEventQueue();
    expect(lists, hasLength(2));
    expect(lists.last, hasLength(2));
  });
}
