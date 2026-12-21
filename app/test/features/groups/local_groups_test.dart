import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:drift/drift.dart' show OrderingTerm, Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:schplitt/core/db/app_database.dart';
import 'package:schplitt/core/db/bundled.dart';
import 'package:schplitt/core/sync/mutation.dart';
import 'package:schplitt/core/sync/sync_service.dart';
import 'package:schplitt/core/sync/sync_store.dart';
import 'package:schplitt/features/categories/data/category_writer.dart';
import 'package:schplitt/features/entries/data/entry_writer.dart';
import 'package:schplitt/features/entries/domain/rates.dart';
import 'package:schplitt/features/entries/domain/split.dart';
import 'package:schplitt/features/groups/data/group_uploader.dart';
import 'package:schplitt/features/groups/data/local_groups.dart';
import 'package:schplitt/features/members/data/group_admin.dart';

import '../../helpers/fake_http.dart';
import '../../helpers/sync_fixtures.dart';

void main() {
  late AppDatabase db;
  late SyncStore store;
  late LocalGroups local;

  setUp(() {
    db = memoryDatabase();
    store = SyncStore(db);
    local = LocalGroups(db, store, () => DateTime.utc(2026, 11, 22));
  });
  tearDown(() => db.close());

  Future<GroupRow> groupRow(String id) =>
      (db.select(db.groups)..where((g) => g.id.equals(id))).getSingle();

  final offline = FakeHttp(
    (request) => throw DioException.connectionError(
      requestOptions: request,
      reason: 'offline',
    ),
  );

  GroupAdmin admin([FakeHttp? http]) {
    final api = fakeApi(http ?? offline);
    return GroupAdmin(db, store, api, SyncService(store, api), local);
  }

  /// A local group "Hütte" with the user and the placeholder Bruno, an
  /// own category, an expense in CHF at a typed rate and a payment.
  Future<({String id, String me, String bruno, String category})>
  hutWithEntries() async {
    final id = await local.create(
      name: 'Hütte',
      baseCurrency: 'EUR',
      myName: 'Ich',
      language: 'de',
    );
    final row = await groupRow(id);
    final bruno = await admin().addPlaceholder(row, 'Bruno');
    final category = await CategoryWriter(db, store).add(row, 'Skipass');
    final writer = EntryWriter(db, store);
    await writer.saveExpense(
      row,
      ExpenseDraft(
        title: 'Fondue',
        categoryId: category,
        spentOn: '2026-11-20',
        amount: 6000,
        currency: 'CHF',
        rate: const RateReady(
          send: '1.06',
          rate: '1.06',
          origin: RateOrigin.manual,
        ),
        payers: {row.me: 6000},
        method: SplitKind.equal,
        split: previewSplit(
          SplitKind.equal,
          6000,
          [(member: row.me, value: ''), (member: bruno, value: '')],
          2,
          'de',
        ) as SplitOk,
        note: null,
      ),
      minorUnits: bundledCurrencies,
    );
    await writer.savePayment(
      row,
      const PaymentDraft(
        fromMemberId: 'later',
        toMemberId: 'later',
        amount: 1000,
        currency: 'EUR',
        rate: RateReady(),
        paidOn: '2026-11-21',
        note: null,
      ).copyFor(bruno, row.me),
      minorUnits: bundledCurrencies,
    );
    return (id: id, me: row.me, bruno: bruno, category: category);
  }

  group('a local group', () {
    test('has the user as owner and the default categories', () async {
      final id = await local.create(
        name: 'Hütte',
        baseCurrency: 'EUR',
        myName: 'Ich',
        language: 'de',
      );

      final row = await groupRow(id);
      expect(row.local, isTrue);
      expect(row.myRole, 'owner');
      final [me] = await db.select(db.members).get();
      expect((me.id, me.displayName, me.role), (row.me, 'Ich', 'owner'));
      final categories = await db.select(db.categories).get();
      expect(categories, hasLength(12));
      expect(categories.every((c) => c.key == null), isTrue);
      final groceries = categories.firstWhere((c) => c.name == 'Lebensmittel');
      expect(groceries.icon, 'basket');
    });

    test('lists only the local groups, by name', () async {
      await store.applyPull(pullOf(pullJson(complete: true)));
      await local.create(
        name: 'b',
        baseCurrency: 'EUR',
        myName: 'Ich',
        language: 'de',
      );
      await local.create(
        name: 'A',
        baseCurrency: 'EUR',
        myName: 'Ich',
        language: 'de',
      );

      expect([for (final g in await local.all()) g.name], ['A', 'b']);
    });

    test('changes stay on the device', () async {
      await hutWithEntries();

      expect(await db.select(db.outbox).get(), isEmpty);
      expect(await db.select(db.expenses).get(), hasLength(1));
      expect(await db.select(db.payments).get(), hasLength(1));
    });

    test('renaming the user renames them in every local group', () async {
      final first = await local.create(
        name: 'A',
        baseCurrency: 'EUR',
        myName: 'Ich',
        language: 'de',
      );
      final second = await local.create(
        name: 'B',
        baseCurrency: 'EUR',
        myName: 'Ich',
        language: 'de',
      );

      await local.renameMe('Thomas');

      final names = {
        for (final m in await db.select(db.members).get()) m.id: m.displayName,
      };
      expect(names[(await groupRow(first)).me], 'Thomas');
      expect(names[(await groupRow(second)).me], 'Thomas');
    });

    test('marks placeholders with entries removed, deletes others', () async {
      final hut = await hutWithEntries();
      final row = await groupRow(hut.id);
      final members = await db.select(db.members).get();
      final bruno = members.firstWhere((m) => m.id == hut.bruno);
      final carla = await admin().addPlaceholder(row, 'Carla');

      await admin().remove(row, bruno);
      await admin().remove(
        row,
        (await db.select(db.members).get()).firstWhere((m) => m.id == carla),
      );

      expect(
        {
          for (final m in await db.select(db.members).get())
            m.displayName: m.removed,
        },
        {'Ich': false, 'Bruno': true},
      );
    });

    test('settings and deleting work without the server', () async {
      final hut = await hutWithEntries();

      await admin().updateGroup(await groupRow(hut.id), name: 'Alm');
      expect((await groupRow(hut.id)).name, 'Alm');

      await admin().deleteGroup(await groupRow(hut.id));
      expect(await db.select(db.groups).get(), isEmpty);
      expect(await db.select(db.expenses).get(), isEmpty);
    });
  });

  group('syncing', () {
    test('neither drops nor pulls local groups', () async {
      final hut = await hutWithEntries();
      final http = FakeHttp(
        (request) => switch (request.path) {
          '/api/v1/currencies' => jsonResponse([
            {'code': 'EUR', 'minorUnits': 2},
          ]),
          // The server has it already, from an upload cut short.
          '/api/v1/groups' => jsonResponse([
            {
              'id': hut.id,
              'name': 'Hütte',
              'baseCurrency': 'EUR',
              'role': 'owner',
              'version': 1,
            },
          ]),
          _ => jsonResponse(null, status: 404),
        },
      );

      await SyncService(store, fakeApi(http)).syncAll();

      expect(
        [for (final r in http.requests) r.path],
        [
          '/api/v1/currencies',
          '/api/v1/receipt-limits',
          // A server before AI settings: 404, which the sync skips.
          '/api/v1/me/ai',
          '/api/v1/groups',
        ],
      );
      expect((await groupRow(hut.id)).local, isTrue);
      expect(await db.select(db.expenses).get(), hasLength(1));
    });

    test('emptying the store for another user keeps local groups', () async {
      final hut = await hutWithEntries();
      await store.applyPull(pullOf(pullJson(complete: true)));

      await db.clear();

      expect(
        [for (final g in await db.select(db.groups).get()) g.id],
        [hut.id],
      );
      expect(await db.select(db.expenses).get(), hasLength(1));
      expect(await db.select(db.categories).get(), isNotEmpty);
    });
  });

  group('uploading', () {
    Map<String, Object?> body(RequestOptions request) => request.data is String
        ? jsonDecode(request.data as String) as Map<String, Object?>
        : request.data as Map<String, Object?>;

    test('creates the group under its IDs and queues everything in it, '
        'in order', () async {
      final hut = await hutWithEntries();
      final http = FakeHttp(
        (request) => switch ((request.method, request.path)) {
          ('POST', '/api/v1/groups') => jsonResponse(
            groupJson(id: hut.id),
            status: 201,
          ),
          // The sync after it fails; the outbox keeps the changes.
          _ => throw DioException.connectionError(
            requestOptions: request,
            reason: 'offline',
          ),
        },
      );
      final api = fakeApi(http);

      await GroupUploader(
        db,
        store,
        api,
        SyncService(store, api),
      ).upload(hut.id);

      final created = body(http.requests.first);
      expect(created['id'], hut.id);
      expect(created['memberId'], hut.me);
      expect(created['name'], 'Hütte');
      // The categories come with it, its own one among the default ones.
      final categories = created['categories']! as List<Object?>;
      expect(categories, hasLength(13));
      expect(
        categories.cast<Map<String, Object?>>().where(
          (c) => c['id'] == hut.category && c['name'] == 'Skipass',
        ),
        hasLength(1),
      );
      final row = await groupRow(hut.id);
      expect(row.local, isFalse);
      expect(row.cursor, isNull);
      final outbox = await (db.select(
        db.outbox,
      )..orderBy([(o) => OrderingTerm.asc(o.seq)])).get();
      expect(
        [for (final o in outbox) o.type],
        ['addPlaceholder', 'createExpense', 'createPayment'],
      );
      expect([for (final o in outbox) o.entityId].first, hut.bruno);
      final expense =
          (jsonDecode(outbox[1].body) as Map<String, Object?>)['expense']!
              as Map<String, Object?>;
      expect(expense['exchangeRate'], '1.06');
      expect(expense['categoryId'], hut.category);
      expect(expense['shares'], hasLength(2));
    });

    test('removes placeholders removed here after their entries', () async {
      final hut = await hutWithEntries();
      final bruno = (await db.select(db.members).get()).firstWhere(
        (m) => m.id == hut.bruno,
      );
      await admin().remove(await groupRow(hut.id), bruno);
      final http = FakeHttp(
        (request) => switch ((request.method, request.path)) {
          ('POST', '/api/v1/groups') => jsonResponse(
            groupJson(id: hut.id),
            status: 201,
          ),
          _ => throw DioException.connectionError(
            requestOptions: request,
            reason: 'offline',
          ),
        },
      );
      final api = fakeApi(http);

      await GroupUploader(
        db,
        store,
        api,
        SyncService(store, api),
      ).upload(hut.id);

      final outbox = await (db.select(
        db.outbox,
      )..orderBy([(o) => OrderingTerm.asc(o.seq)])).get();
      expect(
        [for (final o in outbox) o.type],
        ['addPlaceholder', 'createExpense', 'createPayment', 'removeMember'],
      );
      expect(jsonDecode(outbox.last.body), {
        'type': 'removeMember',
        'id': isA<String>(),
        'groupId': hut.id,
        'memberId': hut.bruno,
        'version': 1,
      });
    });

    for (final (code, byServer) in [(null, true), ('invalid_name', false)]) {
      test(
        'falls back when ${code == null ? 'an older server refuses the '
                  'categories' : 'the server refuses a category'}',
        () async {
          final hut = await hutWithEntries();
          var tries = 0;
          final http = FakeHttp(
            (request) => switch ((request.method, request.path)) {
              ('POST', '/api/v1/groups') when tries++ == 0 => jsonResponse({
                'status': 422,
                'code': ?code,
              }, status: 422),
              ('POST', '/api/v1/groups') => jsonResponse(
                groupJson(id: hut.id),
                status: 201,
              ),
              _ => throw DioException.connectionError(
                requestOptions: request,
                reason: 'offline',
              ),
            },
          );
          final api = fakeApi(http);

          await GroupUploader(
            db,
            store,
            api,
            SyncService(store, api),
          ).upload(hut.id);

          final second = body(http.requests[1]);
          final outbox = await (db.select(
            db.outbox,
          )..orderBy([(o) => OrderingTerm.asc(o.seq)])).get();
          final added = outbox.where((o) => o.type == 'addCategory');
          final expense = Mutation.fromJson(
            outbox.firstWhere((o) => o.type == 'createExpense').body,
          );
          if (byServer) {
            // The older server has the default ones built in: only the
            // group's own is added.
            expect(second.containsKey('categories'), isFalse);
            expect([for (final o in added) o.entityId], [hut.category]);
          } else {
            expect(second['categories'], isEmpty);
            expect(added, hasLength(13));
          }
          expect(expense.request?['categoryId'], hut.category);
        },
      );
    }

    test('sends estimated rates as they are stored', () async {
      final hut = await hutWithEntries();
      await db
          .update(db.expenses)
          .write(const ExpensesCompanion(rateSource: Value('estimate')));
      final http = FakeHttp(
        (request) => switch ((request.method, request.path)) {
          ('POST', '/api/v1/groups') => jsonResponse(
            groupJson(id: hut.id),
            status: 201,
          ),
          _ => throw DioException.connectionError(
            requestOptions: request,
            reason: 'offline',
          ),
        },
      );
      final api = fakeApi(http);

      await GroupUploader(
        db,
        store,
        api,
        SyncService(store, api),
      ).upload(hut.id);

      final created = await (db.select(
        db.outbox,
      )..where((o) => o.type.equals('createExpense'))).getSingle();
      final expense =
          (jsonDecode(created.body) as Map<String, Object?>)['expense']!
              as Map<String, Object?>;
      expect(expense['exchangeRate'], '1.06');
    });

    test('goes on after an earlier upload whose answer got lost', () async {
      final hut = await hutWithEntries();
      final http = FakeHttp(
        (request) => switch ((request.method, request.path)) {
          ('POST', '/api/v1/groups') => jsonResponse({
            'status': 409,
            'code': 'id_taken',
          }, status: 409),
          ('GET', final path) when path == '/api/v1/groups/${hut.id}' =>
            // A newer server took the categories with the group.
            jsonResponse(groupJson(id: hut.id, categoryIcons: true)),
          _ => throw DioException.connectionError(
            requestOptions: request,
            reason: 'offline',
          ),
        },
      );
      final api = fakeApi(http);

      await GroupUploader(
        db,
        store,
        api,
        SyncService(store, api),
      ).upload(hut.id);

      expect((await groupRow(hut.id)).local, isFalse);
      expect(await db.select(db.outbox).get(), hasLength(3));
    });

    test("keeps the group local if its ID is someone else's", () async {
      final hut = await hutWithEntries();
      final http = FakeHttp(
        (request) => switch (request.method) {
          'POST' => jsonResponse({
            'status': 409,
            'code': 'id_taken',
          }, status: 409),
          _ => jsonResponse({'status': 404}, status: 404),
        },
      );
      final api = fakeApi(http);

      await expectLater(
        GroupUploader(db, store, api, SyncService(store, api)).upload(hut.id),
        throwsA(isA<GroupIdTakenException>()),
      );
      expect((await groupRow(hut.id)).local, isTrue);
      expect(await db.select(db.outbox).get(), isEmpty);
    });
  });
}

extension on PaymentDraft {
  PaymentDraft copyFor(String from, String to) => PaymentDraft(
    fromMemberId: from,
    toMemberId: to,
    amount: amount,
    currency: currency,
    rate: rate,
    paidOn: paidOn,
    note: note,
  );
}
