import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:schplitt/core/db/app_database.dart';
import 'package:schplitt/core/sync/mutation.dart';
import 'package:schplitt/core/sync/sync_controller.dart';
import 'package:schplitt/core/sync/sync_store.dart';
import 'package:schplitt/features/categories/presentation/categories_page.dart';

import '../../helpers/fake_sync.dart';
import '../../helpers/pump_app.dart';
import '../../helpers/sync_fixtures.dart';

void main() {
  late AppDatabase db;
  late SyncStore store;

  setUp(() async {
    db = memoryDatabase();
    store = SyncStore(db);
    await store.applyPull(
      pullOf(
        pullJson(
          categories: [
            {'id': uuid(50), 'key': 'groceries', 'version': 1},
            {
              'id': uuid(51),
              'name': 'Skipass',
              'createdBy': bruno,
              'version': 1,
            },
          ],
          complete: true,
        ),
      ),
    );
  });
  tearDown(() => db.close());

  Future<void> pumpPage(WidgetTester tester, {bool owner = true}) async {
    var group = await db.select(db.groups).getSingle();
    if (!owner) group = group.copyWith(myRole: 'member');
    if (!owner) await db.update(db.groups).replace(group);
    await tester.pumpApp(
      CategoriesPage(group: group),
      overrides: [
        databaseProvider.overrideWithValue(db),
        syncControllerProvider.overrideWith(
          () => FakeSyncController(() async {}),
        ),
      ],
    );
    await tester.pumpAndSettle();
  }

  testWidgets('lists the group’s own categories and adds one', (tester) async {
    await pumpPage(tester);
    expect(find.text('Skipass'), findsOneWidget);
    // Built-in categories are not listed.
    expect(find.text('Lebensmittel'), findsNothing);

    await tester.tap(find.text('Neue Kategorie'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), 'skipass');
    await tester.tap(find.text('Hinzufügen'));
    await tester.pumpAndSettle();
    expect(
      find.text('Die Gruppe hat schon eine Kategorie mit diesem Namen.'),
      findsOneWidget,
    );

    await tester.enterText(find.byType(TextFormField), 'Putzmittel ');
    await tester.tap(find.text('Hinzufügen'));
    await tester.pumpAndSettle();
    expect(find.text('Putzmittel'), findsOneWidget);
    final queued = Mutation.fromJson((await store.nextBatch(10)).single.body);
    expect(queued.request, {'name': 'Putzmittel'});
  });

  testWidgets('deletes a category after asking', (tester) async {
    await pumpPage(tester);

    await tester.tap(find.byTooltip('Aktionen für Skipass'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Löschen'));
    await tester.pumpAndSettle();
    expect(find.text('„Skipass“ löschen?'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Löschen'));
    await tester.pumpAndSettle();

    expect(find.text('Skipass'), findsNothing);
    expect(
      find.text('Die Gruppe hat noch keine eigenen Kategorien.'),
      findsOneWidget,
    );
  });

  testWidgets('offers members no actions on others’ categories', (
    tester,
  ) async {
    await pumpPage(tester, owner: false);

    expect(find.text('Skipass'), findsOneWidget);
    expect(find.byTooltip('Aktionen für Skipass'), findsNothing);
    expect(find.text('Neue Kategorie'), findsOneWidget);
  });
}
