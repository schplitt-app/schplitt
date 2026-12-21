import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:schplitt/core/db/app_database.dart';
import 'package:schplitt/core/settings/server_url.dart';
import 'package:schplitt/core/sync/sync_controller.dart';
import 'package:schplitt/core/sync/sync_store.dart';
import 'package:schplitt/features/groups/data/local_groups.dart';
import 'package:schplitt/features/groups/presentation/groups_page.dart';

import '../../helpers/fake_sync.dart';
import '../../helpers/fakes.dart';
import '../../helpers/pump_app.dart';
import '../../helpers/sync_fixtures.dart';

void main() {
  late AppDatabase db;

  setUp(() => db = memoryDatabase());
  tearDown(() => db.close());

  Future<void> storeGroup(
    String id,
    String name, {
    String role = 'member',
    List<Map<String, Object?>> expenses = const [],
  }) => SyncStore(db).applyPull(
    pullOf(
      pullJson(
        group: groupJson(
          id: id,
          name: name,
          members: [
            memberJson(alice, 'Alice', role: role),
            memberJson(bruno, 'Bruno'),
          ],
        ),
        expenses: expenses,
        complete: true,
      ),
    ),
  );

  testWidgets('lists the stored groups and marks those the user runs', (
    tester,
  ) async {
    await storeGroup(uuid(101), 'WG Lindenstraße');
    await storeGroup(uuid(102), 'Rom 2027', role: 'owner');
    final sync = FakeSyncController(() async {});

    await tester.pumpApp(
      const GroupsPage(),
      overrides: [
        databaseProvider.overrideWithValue(db),
        signedIn,
        syncControllerProvider.overrideWith(() => sync),
      ],
    );
    await tester.pumpAndSettle();

    expect(find.text('Rom 2027'), findsOneWidget);
    expect(find.text('WG Lindenstraße'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('Rom 2027')).dy,
      lessThan(tester.getTopLeft(find.text('WG Lindenstraße')).dy),
    );
    expect(find.text('Du bist quitt'), findsNWidgets(2));
    expect(find.text('Admin'), findsOneWidget);
  });

  testWidgets("shows the user's own balance in each group", (tester) async {
    // Alice paid 30 € for both, Bruno 50 € for both.
    await storeGroup(
      uuid(101),
      'WG Lindenstraße',
      expenses: [
        expenseJson(uuid(10), amount: 3000, shares: {alice: 1500, bruno: 1500}),
      ],
    );
    await storeGroup(
      uuid(102),
      'Rom 2027',
      expenses: [
        expenseJson(
          uuid(11),
          amount: 5000,
          payer: bruno,
          shares: {alice: 2500, bruno: 2500},
        ),
      ],
    );

    await tester.pumpApp(
      const GroupsPage(),
      overrides: [
        databaseProvider.overrideWithValue(db),
        signedIn,
        syncControllerProvider.overrideWith(
          () => FakeSyncController(() async {}),
        ),
      ],
    );
    await tester.pumpAndSettle();

    expect(find.text('Du bekommst 15,00\u00a0€'), findsOneWidget);
    expect(find.text('Du schuldest 25,00\u00a0€'), findsOneWidget);
  });

  testWidgets('explains what to do without groups', (tester) async {
    final sync = FakeSyncController(() async {});
    await tester.pumpApp(
      const GroupsPage(),
      overrides: [
        databaseProvider.overrideWithValue(db),
        signedIn,
        syncControllerProvider.overrideWith(() => sync),
      ],
    );
    await tester.runAsync(sync.sync);
    await tester.pumpAndSettle();

    expect(find.textContaining('Noch keine Gruppe'), findsOneWidget);
  });

  testWidgets('offers to try again when the first sync fails', (tester) async {
    var offline = true;
    final sync = FakeSyncController(() async {
      if (offline) {
        throw DioException.connectionError(
          requestOptions: RequestOptions(),
          reason: 'refused',
        );
      }
      await storeGroup(uuid(101), 'Rom 2027');
    });
    await tester.pumpApp(
      const GroupsPage(),
      overrides: [
        databaseProvider.overrideWithValue(db),
        signedIn,
        syncControllerProvider.overrideWith(() => sync),
      ],
    );
    await tester.runAsync(sync.sync);
    await tester.pumpAndSettle();

    expect(find.textContaining('nicht erreichbar'), findsOneWidget);
    offline = false;
    await tester.tap(find.text('Erneut versuchen'));
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pumpAndSettle();
    expect(find.text('Rom 2027'), findsOneWidget);
    expect(sync.syncs, 2);
  });

  testWidgets('shows stored groups while offline', (tester) async {
    await storeGroup(uuid(101), 'Rom 2027');
    final sync = FakeSyncController(
      () async => throw DioException.connectionError(
        requestOptions: RequestOptions(),
        reason: 'refused',
      ),
    );
    await tester.pumpApp(
      const GroupsPage(),
      overrides: [
        databaseProvider.overrideWithValue(db),
        signedIn,
        syncControllerProvider.overrideWith(() => sync),
      ],
    );
    await tester.runAsync(sync.sync);
    await tester.pumpAndSettle();

    expect(find.text('Rom 2027'), findsOneWidget);
    expect(find.byTooltip(RegExp('^Offline')), findsOneWidget);
  });

  testWidgets('signed out, shows only the groups on this device', (
    tester,
  ) async {
    await storeGroup(uuid(101), 'WG Lindenstraße');
    await LocalGroups(
      db,
      SyncStore(db),
    ).create(name: 'Hütte', baseCurrency: 'EUR', myName: 'Ich', language: 'de');

    await tester.pumpApp(
      const GroupsPage(),
      overrides: [
        databaseProvider.overrideWithValue(db),
        serverUrlStoreProvider.overrideWithValue(InMemoryServerUrlStore()),
      ],
    );
    await tester.pumpAndSettle();

    expect(find.text('Hütte'), findsOneWidget);
    expect(find.text('WG Lindenstraße'), findsNothing);
    expect(find.textContaining('Nur auf diesem Gerät'), findsOneWidget);
    expect(find.text('Nicht angemeldet'), findsOneWidget);
  });
}
