import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:schplitt/core/db/app_database.dart';
import 'package:schplitt/core/sync/mutation.dart';
import 'package:schplitt/core/sync/sync_service.dart';
import 'package:schplitt/core/sync/sync_store.dart';
import 'package:schplitt/features/groups/data/local_groups.dart';
import 'package:schplitt/features/members/data/group_admin.dart';
import 'package:schplitt_api/schplitt_api.dart';

import '../../helpers/fake_http.dart';
import '../../helpers/sync_fixtures.dart';

void main() {
  late AppDatabase db;
  late SyncStore store;

  setUp(() async {
    db = memoryDatabase();
    store = SyncStore(db);
    await store.applyPull(pullOf(pullJson(complete: true)));
  });
  tearDown(() => db.close());

  GroupAdmin adminWith(FakeHttp http) {
    final api = fakeApi(http);
    return GroupAdmin(
      db,
      store,
      api,
      SyncService(store, api),
      LocalGroups(db, store),
    );
  }

  Future<GroupRow> rom() => db.select(db.groups).getSingle();
  Future<MemberRow> member(String id) =>
      (db.select(db.members)..where((m) => m.id.equals(id))).getSingle();
  Map<String, Object?> body(RequestOptions request) =>
      (request.data is String
              ? jsonDecode(request.data as String)
              : request.data)
          as Map<String, Object?>;

  test('adds a placeholder offline and shows it at once', () async {
    final http = FakeHttp((_) => throw StateError('no request expected'));

    final id = await adminWith(http).addPlaceholder(await rom(), 'Carla');

    final row = await member(id);
    expect(row.displayName, 'Carla');
    expect(row.placeholder, isTrue);
    final queued = Mutation.fromJson((await store.nextBatch(10)).single.body);
    expect(queued.type, MutationType.addPlaceholder);
    expect(queued.request, {'displayName': 'Carla'});

    // A pull before the push leaves it in place.
    await store.applyPull(pullOf(pullJson()));
    expect((await member(id)).displayName, 'Carla');
    expect(http.requests, isEmpty);
  });

  test('changes a role on the server, then pulls the group', () async {
    final http = FakeHttp(
      (request) => request.method == 'PATCH'
          ? jsonResponse(memberJson(bruno, 'Bruno', role: 'owner'))
          : jsonResponse(
              pullJson(
                group: groupJson(
                  members: [
                    memberJson(alice, 'Alice', role: 'owner'),
                    memberJson(bruno, 'Bruno', role: 'owner'),
                  ],
                ),
                cursor: '11',
              ),
            ),
    );

    await adminWith(http)
        .setRole(await rom(), await member(bruno), MemberRole.owner);

    final [patch, pull] = http.requests;
    expect(patch.path, '/api/v1/groups/$groupId/members/$bruno');
    expect(body(patch), {'version': 1, 'role': 'owner'});
    expect(pull.path, '/api/v1/sync/pull');
    expect((await member(bruno)).role, 'owner');
  });

  test('sends only what changed in the settings', () async {
    final http = FakeHttp(
      (request) => request.method == 'PATCH'
          ? jsonResponse(groupJson())
          : jsonResponse(pullJson()),
    );

    await adminWith(http).updateGroup(await rom(), name: 'Rom 2028');

    expect(body(http.requests.first), {'version': 1, 'name': 'Rom 2028'});
  });

  group('leave', () {
    test('sends pending changes first, then drops the group', () async {
      final http = FakeHttp((request) {
        if (request.path == '/api/v1/sync/push') {
          final ids = [
            for (final m in body(request)['mutations']! as List)
              (m as Map)['id'],
          ];
          return jsonResponse({
            'results': [
              for (final id in ids) {'id': id, 'outcome': 'applied'},
            ],
          });
        }
        return ResponseBody.fromString('', 204);
      });
      final admin = adminWith(http);
      await admin.addPlaceholder(await rom(), 'Carla');

      await admin.leave(await rom());

      expect(
        [for (final r in http.requests) '${r.method} ${r.path}'],
        [
          'POST /api/v1/sync/push',
          'DELETE /api/v1/groups/$groupId/members/$alice',
        ],
      );
      expect(await db.select(db.groups).get(), isEmpty);
    });

    test('refuses while changes cannot be sent', () async {
      final http = FakeHttp(
        (request) => jsonResponse({
          'results': [
            {'id': 'other', 'outcome': 'applied'},
          ],
        }),
      );
      final admin = adminWith(http);
      await admin.addPlaceholder(await rom(), 'Carla');

      await expectLater(
        admin.leave(await rom()),
        throwsA(isA<UnsentChangesException>()),
      );
      expect(await db.select(db.groups).get(), hasLength(1));
    });
  });

  test('leaving refuses while a refused change waits for the user', () async {
    final http = FakeHttp((_) => throw StateError('no request expected'));
    final mutation = Mutation.deleteExpense(
      groupId: groupId,
      expenseId: uuid(10),
      version: 1,
    );
    await store.enqueue(mutation);
    await store.settle(await store.nextBatch(10), {
      mutation.id: const Refused(status: 403, code: 'forbidden'),
    });
    final admin = GroupAdmin(
      db,
      store,
      fakeApi(http),
      SyncService(store, fakeApi(http)),
      LocalGroups(db, store),
    );

    await expectLater(
      admin.leave(await rom()),
      throwsA(isA<UnsentChangesException>()),
    );
    expect(await db.select(db.groups).get(), hasLength(1));
  });

  test('deleting the group drops it here', () async {
    final http = FakeHttp((_) => ResponseBody.fromString('', 204));

    await adminWith(http).deleteGroup(await rom());

    expect(http.requests.single.method, 'DELETE');
    expect(http.requests.single.queryParameters, {'version': 1});
    expect(await db.select(db.groups).get(), isEmpty);
  });
}
