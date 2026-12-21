import 'package:drift/drift.dart' show Value;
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
          group: groupJson(categoryIcons: true),
          categories: [
            // Without a creator, as the group started with it.
            {
              'id': uuid(50),
              'name': 'Lebensmittel',
              'icon': 'basket',
              'version': 1,
            },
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

  testWidgets('lists the group’s categories and adds one', (tester) async {
    await pumpPage(tester);
    expect(find.text('Skipass'), findsOneWidget);
    expect(find.text('Lebensmittel'), findsOneWidget);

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
    await tester.ensureVisible(find.byTooltip('Putzen'));
    await tester.tap(find.byTooltip('Putzen'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Etikett'));
    await tester.tap(find.text('Hinzufügen'));
    await tester.pumpAndSettle();
    expect(find.text('Putzmittel'), findsOneWidget);
    final queued = Mutation.fromJson((await store.nextBatch(10)).single.body);
    expect(queued.request, {'name': 'Putzmittel', 'icon': 'tag'});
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
  });

  Future<void> deleteGroceries(WidgetTester tester) async {
    await tester.tap(find.byTooltip('Aktionen für Lebensmittel'));
    await tester.pumpAndSettle();
    // Built-in categories keep their name.
    expect(find.text('Umbenennen'), findsNothing);
    await tester.tap(find.text('Löschen'));
    await tester.pumpAndSettle();
    expect(find.text('Ihre Ausgaben verlieren die Kategorie.'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Löschen'));
    await tester.pumpAndSettle();
  }

  testWidgets('deletes a built-in category after asking', (tester) async {
    await pumpPage(tester);
    await deleteGroceries(tester);

    expect(find.text('Lebensmittel'), findsNothing);
    final [deleted] = await store.nextBatch(10);
    expect(deleted.type, 'deleteCategory');
  });

  testWidgets('leaves built-in categories alone with an older server', (
    tester,
  ) async {
    await store.applyPull(
      pullOf(
        pullJson(
          categories: [
            {
              'id': '00000000-0000-7000-8000-000000000001',
              'key': 'groceries',
              'version': 1,
            },
          ],
          complete: true,
        ),
      ),
    );
    await pumpPage(tester);

    expect(find.text('Lebensmittel'), findsOneWidget);
    expect(find.byTooltip('Aktionen für Lebensmittel'), findsNothing);
  });

  testWidgets('offers members no actions on others’ categories', (
    tester,
  ) async {
    await pumpPage(tester, owner: false);

    expect(find.text('Skipass'), findsOneWidget);
    expect(find.byTooltip('Aktionen für Skipass'), findsNothing);
    expect(find.byTooltip('Aktionen für Lebensmittel'), findsNothing);
    expect(find.text('Neue Kategorie'), findsOneWidget);
  });

  testWidgets('keeps an icon this version does not know', (tester) async {
    await db
        .update(db.categories)
        .write(const CategoriesCompanion(icon: Value('scooter')));
    await pumpPage(tester);

    await tester.tap(find.byTooltip('Aktionen für Skipass'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Bearbeiten'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), 'Liftpass');
    await tester.tap(find.text('Speichern'));
    await tester.pumpAndSettle();

    final renamed = Mutation.fromJson((await store.nextBatch(10)).single.body);
    expect(renamed.request, {'version': 1, 'name': 'Liftpass'});
  });
}
