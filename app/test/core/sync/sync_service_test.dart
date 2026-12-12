import 'dart:async';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:schplitt/core/db/app_database.dart';
import 'package:schplitt/core/sync/mutation.dart';
import 'package:schplitt/core/sync/sync_service.dart';
import 'package:schplitt/core/sync/sync_store.dart';
import 'package:schplitt_api/schplitt_api.dart';

import '../../helpers/fake_http.dart';
import '../../helpers/sync_fixtures.dart';

void main() {
  late AppDatabase db;
  late SyncStore store;

  setUp(() {
    db = memoryDatabase();
    store = SyncStore(db);
  });
  tearDown(() => db.close());

  Mutation deletion(String expenseId) => Mutation.deleteExpense(
    groupId: groupId,
    expenseId: expenseId,
    version: 1,
  );

  List<Object?> pushedIds(RequestOptions request) => [
    for (final mutation
        in (request.data as Map<String, Object?>)['mutations']!
            as List<Object?>)
      (mutation! as Map<String, Object?>)['id'],
  ];

  ResponseBody applyAll(RequestOptions request) => jsonResponse({
    'results': [
      for (final id in pushedIds(request)) {'id': id, 'outcome': 'applied'},
    ],
  });

  group('push', () {
    test('sends the outbox in order and empties it', () async {
      final first = deletion(uuid(10));
      final second = deletion(uuid(11));
      await store.enqueue(first);
      await store.enqueue(second);
      final http = FakeHttp(applyAll);

      await SyncService(store, fakeApi(http)).push();

      expect(http.requests.single.path, '/api/v1/sync/push');
      expect(pushedIds(http.requests.single), [first.id, second.id]);
      expect(await store.nextBatch(100), isEmpty);
    });

    test('sends at most 100 at a time', () async {
      for (var i = 0; i < 150; i++) {
        await store.enqueue(deletion(uuid(1000 + i)));
      }
      final http = FakeHttp(applyAll);

      await SyncService(store, fakeApi(http)).push();

      expect([for (final r in http.requests) pushedIds(r).length], [100, 50]);
      expect(await store.nextBatch(100), isEmpty);
    });

    test('keeps the outbox when the server cannot be reached', () async {
      await store.enqueue(deletion(uuid(10)));
      final http = FakeHttp(
        (request) => throw DioException.connectionError(
          requestOptions: request,
          reason: 'offline',
        ),
      );

      await expectLater(
        SyncService(store, fakeApi(http)).push(),
        throwsA(isA<DioException>()),
      );
      expect(await store.nextBatch(100), hasLength(1));
    });

    test('keeps refused mutations as issues', () async {
      final mutation = deletion(uuid(10));
      await store.enqueue(mutation);
      final http = FakeHttp(
        (request) => jsonResponse({
          'results': [
            {
              'id': mutation.id,
              'outcome': 'failed',
              'problem': {
                'type': 'about:blank',
                'title': 'Conflict',
                'status': 409,
                'code': 'version_conflict',
              },
            },
          ],
        }),
      );

      await SyncService(store, fakeApi(http)).push();

      final issue = await db.select(db.syncIssues).getSingle();
      expect(issue.status, 409);
      expect(issue.code, 'version_conflict');
    });

    test('a push refused as a whole does not block the outbox', () async {
      await store.enqueue(deletion(uuid(10)));
      final http = FakeHttp(
        (request) => jsonResponse({
          'type': 'about:blank',
          'title': 'Unprocessable',
          'status': 422,
          'code': 'invalid_mutation',
        }, status: 422),
      );

      await SyncService(store, fakeApi(http)).push();

      expect(await store.nextBatch(100), isEmpty);
      expect(
        (await db.select(db.syncIssues).getSingle()).code,
        'invalid_mutation',
      );
    });
  });

  test('a push refused as a whole is retried one by one', () async {
    final good = deletion(uuid(10));
    final bad = deletion(uuid(11));
    await store.enqueue(good);
    await store.enqueue(bad);
    final http = FakeHttp((request) {
      final ids = pushedIds(request);
      if (ids.length > 1 || ids.single == bad.id) {
        return jsonResponse({
          'type': 'about:blank',
          'title': 'Unprocessable',
          'status': 422,
          'code': 'invalid_mutation',
        }, status: 422);
      }
      return applyAll(request);
    });

    await SyncService(store, fakeApi(http)).push();

    expect(await store.nextBatch(100), isEmpty);
    final issue = await db.select(db.syncIssues).getSingle();
    expect(issue.mutationId, bad.id);
  });

  test('keeps the outbox when the answer is not a push result', () async {
    await store.enqueue(deletion(uuid(10)));
    final http = FakeHttp(
      (request) => ResponseBody.fromString(
        '<html>Sign in to the hotel wifi</html>',
        200,
        headers: {
          Headers.contentTypeHeader: ['text/html'],
        },
      ),
    );

    await expectLater(
      SyncService(store, fakeApi(http)).push(),
      throwsFormatException,
    );
    expect(await store.nextBatch(100), hasLength(1));
  });

  group('pullGroup', () {
    test('continues from the stored cursor', () async {
      await store.applyPull(pullOf(pullJson(cursor: '42', complete: true)));
      final http = FakeHttp((request) => jsonResponse(pullJson(cursor: '43')));

      await SyncService(store, fakeApi(http)).pullGroup(groupId);

      expect(http.requests.single.queryParameters, {
        'group': groupId,
        'since': '42',
      });
      expect(await store.cursorOf(groupId), '43');
    });

    test('drops a group the user is no longer in', () async {
      await store.applyPull(pullOf(pullJson(complete: true)));
      final http = FakeHttp(
        (request) => jsonResponse({
          'type': 'about:blank',
          'title': 'Not Found',
          'status': 404,
        }, status: 404),
      );

      await SyncService(store, fakeApi(http)).pullGroup(groupId);

      expect(await db.select(db.groups).get(), isEmpty);
    });

    test('starts over when the server does not know the cursor', () async {
      await store.applyPull(pullOf(pullJson(cursor: '42', complete: true)));
      final http = FakeHttp(
        (request) => request.queryParameters.containsKey('since')
            ? jsonResponse({
                'type': 'about:blank',
                'title': 'Unprocessable',
                'status': 422,
                'code': 'invalid_cursor',
              }, status: 422)
            : jsonResponse(pullJson(cursor: '7', complete: true)),
      );

      await SyncService(store, fakeApi(http)).pullGroup(groupId);

      expect(http.requests, hasLength(2));
      expect(await store.cursorOf(groupId), '7');
    });

    test('pulls a new group in pages and stores them together', () async {
      await store.applyPull(
        pullOf(
          pullJson(
            expenses: [expenseJson(uuid(9))],
            cursor: '1',
            complete: true,
          ),
        ),
      );
      await db
          .update(db.groups)
          .write(const GroupsCompanion(cursor: Value(null)));
      final http = FakeHttp(
        (request) => switch (request.queryParameters['page']) {
          null => jsonResponse({
            ...pullJson(expenses: [expenseJson(uuid(10))], complete: true),
            'cursor': '5',
            'nextPage': 'p2',
          }),
          'p2' => jsonResponse({
            ...pullJson(
              expenses: [expenseJson(uuid(11))],
              payments: [paymentJson(uuid(20), from: alice, to: bruno)],
              complete: true,
            ),
            'cursor': '5',
          }),
          _ => jsonResponse(null, status: 404),
        },
      );

      await SyncService(store, fakeApi(http)).pullGroup(groupId);

      expect(
        [for (final r in http.requests) r.queryParameters],
        [
          {'group': groupId, 'limit': SyncService.pageSize},
          {'group': groupId, 'limit': SyncService.pageSize, 'page': 'p2'},
        ],
      );
      // The expense missing from every page is gone only after the last.
      expect(
        [for (final e in await db.select(db.expenses).get()) e.id]..sort(),
        [uuid(10), uuid(11)],
      );
      expect(await db.select(db.payments).get(), hasLength(1));
      expect(await store.cursorOf(groupId), '5');
    });

    test('pulls whole from servers without pages', () async {
      final http = FakeHttp(
        (request) => request.queryParameters.containsKey('limit')
            ? jsonResponse({
                'type': 'about:blank',
                'title': 'Bad Request',
                'status': 400,
              }, status: 400)
            : jsonResponse(
                pullJson(expenses: [expenseJson(uuid(10))], complete: true),
              ),
      );

      await SyncService(store, fakeApi(http)).pullGroup(groupId);

      expect(http.requests, hasLength(2));
      expect(await db.select(db.expenses).get(), hasLength(1));
    });
  });

  test('syncAll pushes, then pulls every group of the user', () async {
    await store.applyPull(
      pullOf(pullJson(group: groupJson(id: uuid(101)), complete: true)),
    );
    final mutation = deletion(uuid(10));
    await store.enqueue(mutation);
    final http = FakeHttp((request) {
      return switch (request.path) {
        '/api/v1/sync/push' => applyAll(request),
        '/api/v1/currencies' => jsonResponse([
          {'code': 'EUR', 'minorUnits': 2},
          {'code': 'JPY', 'minorUnits': 0},
        ]),
        '/api/v1/receipt-limits' => jsonResponse({
          'maxBytes': 5000000,
          'maxPerExpense': 4,
          'uploadsPerHour': 50,
        }),
        '/api/v1/me/ai' => jsonResponse({
          'access': 'read',
          'apps': <Object>[],
          'keys': <Object>[],
          'maxClients': 3,
        }),
        '/api/v1/groups' => jsonResponse([
          {
            'id': groupId,
            'name': 'Rom 2027',
            'baseCurrency': 'EUR',
            'role': 'owner',
            'version': 1,
          },
        ]),
        '/api/v1/sync/pull' => jsonResponse(
          pullJson(expenses: [expenseJson(uuid(10))], complete: true),
        ),
        _ => jsonResponse(null, status: 404),
      };
    });

    await SyncService(store, fakeApi(http)).syncAll();

    expect(
      [for (final r in http.requests) r.path],
      [
        '/api/v1/sync/push',
        '/api/v1/currencies',
        '/api/v1/receipt-limits',
        '/api/v1/me/ai',
        '/api/v1/groups',
        '/api/v1/sync/pull',
      ],
    );
    expect(
      {for (final row in await db.select(db.meta).get()) row.key: row.value},
      {
        'receipt_max_bytes': '5000000',
        'receipts_per_expense': '4',
        'agent_access': 'read',
      },
    );
    // The group the user left is gone, the other one is there.
    expect([for (final g in await db.select(db.groups).get()) g.id], [groupId]);
    expect(await db.select(db.currencies).get(), hasLength(2));
    expect(await db.select(db.expenses).get(), hasLength(1));
  });

  test('runs one operation at a time', () async {
    await store.applyPull(pullOf(pullJson(complete: true)));
    await store.enqueue(deletion(uuid(10)));
    final gate = Completer<void>();
    final http = _GatedHttp((request) async {
      if (request.path == '/api/v1/sync/push') {
        await gate.future;
        return applyAll(request);
      }
      return jsonResponse(pullJson(cursor: '11'));
    });
    final gated = SyncService(store, _api(http));

    final push = gated.push();
    final pull = gated.pullGroup(groupId);
    await pumpEventQueue();
    // The pull waits for the push, which waits for the server.
    expect(http.paths, ['/api/v1/sync/push']);

    gate.complete();
    await Future.wait([push, pull]);
    expect(http.paths, ['/api/v1/sync/push', '/api/v1/sync/pull']);
  });
}

/// Answers asynchronously, so a test can hold a request back.
class _GatedHttp implements HttpClientAdapter {
  _GatedHttp(this.handle);

  final Future<ResponseBody> Function(RequestOptions options) handle;
  final paths = <String>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) {
    paths.add(options.path);
    return handle(options);
  }

  @override
  void close({bool force = false}) {}
}

SchplittApi _api(HttpClientAdapter adapter) {
  final dio = Dio(BaseOptions(baseUrl: 'https://schplitt.example'))
    ..httpClientAdapter = adapter;
  return SchplittApi(dio: dio, interceptors: const []);
}
