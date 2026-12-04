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

  Future<void> storeGroup(String id, String name, {String role = 'member'}) =>
      SyncStore(db).applyPull(
        pullOf(
          pullJson(
            group: groupJson(
              id: id,
              name: name,
              members: [memberJson(alice, 'Alice', role: role)],
            ),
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
    expect(find.text('Abrechnung in EUR'), findsNWidgets(2));
    expect(find.text('Admin'), findsOneWidget);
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
    ).create(name: 'Hütte', baseCurrency: 'EUR', myName: 'Ich');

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
