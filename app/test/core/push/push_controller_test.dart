import 'package:dio/dio.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:schplitt/core/api/api_client.dart';
import 'package:schplitt/core/auth/auth_controller.dart';
import 'package:schplitt/core/auth/token_store.dart';
import 'package:schplitt/core/db/app_database.dart';
import 'package:schplitt/core/push/device_registration.dart';
import 'package:schplitt/core/push/push_controller.dart';
import 'package:schplitt/core/push/push_platform.dart';
import 'package:schplitt/core/push/push_text.dart';
import 'package:schplitt/core/settings/device_settings.dart';
import 'package:schplitt/core/settings/server_url.dart';
import 'package:schplitt/core/sync/sync_controller.dart';
import 'package:schplitt/core/sync/sync_store.dart';

import '../../helpers/fake_http.dart';
import '../../helpers/fake_push.dart';
import '../../helpers/fake_sync.dart';
import '../../helpers/fakes.dart';
import '../../helpers/sync_fixtures.dart';

void main() {
  late AppDatabase db;
  late SyncStore store;
  late FakePushPlatform platform;
  late FakeSyncController sync;
  late Future<void> Function() syncResult;
  late ResponseBody Function(RequestOptions) answer;
  late FakeHttp http;

  ResponseBody device(RequestOptions options) => jsonResponse({
    'id': options.path.split('/').last,
    'transport': 'fcm',
    'notifications': {
      'newExpenses': true,
      'changedExpenses': true,
      'payments': true,
      'newMembers': true,
      'paymentReminders': true,
    },
  });

  setUp(() {
    db = memoryDatabase();
    addTearDown(db.close);
    store = SyncStore(db, () => DateTime.utc(2026, 11, 18));
    platform = FakePushPlatform();
    syncResult = () async {};
    answer = device;
    http = FakeHttp((options) => answer(options));
  });

  Future<ProviderContainer> start() async {
    final container = ProviderContainer(
      overrides: [
        serverUrlStoreProvider.overrideWithValue(
          InMemoryServerUrlStore(Uri.parse('https://schplitt.example')),
        ),
        tokenStoreProvider.overrideWithValue(InMemoryTokenStore()),
        initialSessionProvider.overrideWithValue(
          sessionExpiringAt(DateTime.utc(2100)),
        ),
        databaseProvider.overrideWithValue(db),
        apiProvider.overrideWithValue(fakeApi(http)),
        pushPlatformProvider.overrideWithValue(platform),
        pushDeviceStoreProvider.overrideWithValue(InMemoryPushDeviceStore()),
        syncControllerProvider.overrideWith(
          () => sync = FakeSyncController(() => syncResult()),
        ),
      ],
    );
    addTearDown(container.dispose);
    container.read(pushControllerProvider);
    await pumpEventQueue();
    return container;
  }

  Future<void> message(
    String type,
    String entryId, {
    bool visible = false,
    String locale = 'de-DE',
  }) => platform.handler!.onMessage(
    IncomingPush(
      data: {
        'type': type,
        'groupId': groupId,
        if (type.startsWith('payment'))
          'paymentId': entryId
        else
          'expenseId': entryId,
      },
      visible: visible,
      locale: locale,
    ),
  );

  Future<void> memberMessage(String type, String memberId) =>
      platform.handler!.onMessage(
        IncomingPush(
          data: {'type': type, 'groupId': groupId, 'memberId': memberId},
          visible: false,
          locale: 'en',
        ),
      );

  test('says who joined, after syncing their membership', () async {
    await start();
    syncResult = () => store.applyPull(
      pullOf(
        pullJson(
          group: groupJson(
            members: [
              memberJson(alice, 'Alice', role: 'owner'),
              memberJson(bruno, 'Bruno'),
              memberJson(carla, 'Carla'),
            ],
          ),
          complete: true,
        ),
      ),
    );

    await memberMessage('member_joined', carla);

    expect(sync.syncs, 1);
    final note = platform.shown.single;
    expect(note.title, 'Rom 2027');
    expect(note.body, 'Carla joined the group');
    expect(note.tag, 'joined:$carla');
  });

  test('a reminder says what the user pays now', () async {
    await start();
    // Bruno paid 40 € for both: Alice owes him 20 €.
    syncResult = () => store.applyPull(
      pullOf(
        pullJson(
          expenses: [expenseJson(uuid(10), payer: bruno)],
          complete: true,
        ),
      ),
    );

    await memberMessage('payment_reminder', bruno);

    expect(
      platform.shown.single.body,
      'Bruno asks you to settle up: €20.00 to Bruno',
    );
  });

  test('a reminder about a settled debt only says who asks', () async {
    await start();
    syncResult = () => store.applyPull(pullOf(pullJson(complete: true)));

    await memberMessage('payment_reminder', bruno);

    expect(platform.shown.single.body, 'Bruno asks you to settle up');
  });

  test('registers the device at start', () async {
    await start();

    expect(http.requests.single.method, 'PUT');
  });

  test('registers after the next sync when it failed', () async {
    answer = (_) => jsonResponse({'code': 'internal'}, status: 500);
    final container = await start();
    expect(container.read(deviceRegistrationProvider).registered, isFalse);

    answer = device;
    await sync.sync();
    await pumpEventQueue();

    expect(container.read(deviceRegistrationProvider).registered, isTrue);
    expect(http.requests, hasLength(2));
  });

  test('syncs and shows a new expense from the store', () async {
    await start();
    syncResult = () => store.applyPull(
      pullOf(
        pullJson(
          expenses: [
            {...expenseJson(uuid(10), amount: 4250), 'createdBy': bruno},
          ],
          complete: true,
        ),
      ),
    );

    await message('expense_created', uuid(10));

    expect(sync.syncs, 1);
    final note = platform.shown.single;
    expect(note.title, 'Rom 2027');
    expect(note.body, 'Bruno hat „Pizza“ eingetragen: 42,50 €');
    expect(note.tag, uuid(10));
    expect(note.groupId, groupId);
  });

  test('writes in the language chosen in the app', () async {
    final container = await start();
    await container.read(deviceSettingsProvider.notifier).setLanguage('en');
    syncResult = () => store.applyPull(
      pullOf(
        pullJson(
          expenses: [
            {...expenseJson(uuid(10), amount: 4250), 'createdBy': bruno},
          ],
          complete: true,
        ),
      ),
    );

    await message('expense_created', uuid(10));

    expect(platform.shown.single.body, startsWith('Bruno added'));
  });

  test('shows a deleted expense as it was stored', () async {
    await store.applyPull(
      pullOf(pullJson(expenses: [expenseJson(uuid(10))], complete: true)),
    );
    await start();
    syncResult = () => store.applyPull(
      pullOf(pullJson(deletedExpenseIds: [uuid(10)], cursor: '11')),
    );

    await message('expense_deleted', uuid(10), locale: 'en-GB');

    expect(await loadSnapshot(db, _expense(uuid(10))), isNull);
    expect(platform.shown.single.body, 'Expense “Pizza” deleted: €40.00');
  });

  test('names the people of a payment', () async {
    await start();
    syncResult = () => store.applyPull(
      pullOf(pullJson(payments: [paymentJson(uuid(20))], complete: true)),
    );

    await message('payment_created', uuid(20), locale: 'en');

    // Alice is the user.
    expect(platform.shown.single.body, 'New payment from Bruno to you: €15.00');
  });

  test('says what happened when the sync fails', () async {
    await store.applyPull(pullOf(pullJson(complete: true)));
    await start();
    syncResult = () async => throw Exception('offline');

    await message('payment_changed', uuid(20), locale: 'fr-FR');

    expect(platform.shown.single.title, 'Rom 2027');
    expect(platform.shown.single.body, 'A payment was changed');
  });

  test('shows nothing for a group the user is not in', () async {
    await start();

    await message('expense_created', uuid(10));

    expect(sync.syncs, 1);
    expect(platform.shown, isEmpty);
  });

  test('only syncs while the app is on screen', () async {
    await start();

    await message('expense_created', uuid(10), visible: true);
    await pumpEventQueue();

    expect(sync.syncs, 1);
    expect(platform.shown, isEmpty);
  });

  test('ignores messages it does not know', () async {
    await start();

    await platform.handler!.onMessage(
      const IncomingPush(
        data: {'type': 'receipt_created'},
        visible: false,
        locale: 'de',
      ),
    );

    expect(sync.syncs, 0);
    expect(platform.shown, isEmpty);
  });

  test('a new token registers again', () async {
    await start();

    await platform.handler!.onToken(const PushToken('token-2'));

    expect(http.requests, hasLength(2));
    expect(http.requests.last.data.toString(), contains('token-2'));
  });

  test('budgetFor fits the sync before the deadline', () {
    final now = DateTime.utc(2026, 11, 22, 12);
    expect(budgetFor(null, now), PushController.syncBudget);
    expect(
      budgetFor(now.add(const Duration(seconds: 30)), now),
      PushController.syncBudget,
    );
    expect(
      budgetFor(now.add(const Duration(seconds: 5)), now),
      const Duration(seconds: 3),
    );
    expect(budgetFor(now.add(const Duration(seconds: 1)), now), Duration.zero);
  });

  test('localeOf falls back to English', () {
    expect(localeOf('de-DE'), const Locale('de'));
    expect(localeOf('de_AT'), const Locale('de'));
    expect(localeOf('EN'), const Locale('en'));
    expect(localeOf('fr-FR'), const Locale('en'));
  });
}

EntrySubject _expense(String id) =>
    PushSubject.parse({
          'type': 'expense_created',
          'groupId': groupId,
          'expenseId': id,
        })!
        as EntrySubject;
