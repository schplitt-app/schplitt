import 'dart:convert';

import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:schplitt/core/db/app_database.dart';
import 'package:schplitt/core/sync/sync_controller.dart';
import 'package:schplitt/core/sync/sync_store.dart';
import 'package:schplitt/features/entries/data/entry_writer.dart';
import 'package:schplitt/features/groups/presentation/group_page.dart';
import 'package:schplitt_api/schplitt_api.dart';

import '../../helpers/fake_rates.dart';
import '../../helpers/fake_sync.dart';
import '../../helpers/fakes.dart';
import '../../helpers/pump_app.dart';
import '../../helpers/sync_fixtures.dart';

void main() {
  late AppDatabase db;
  late SyncStore store;
  late FakeSyncController sync;

  Future<void> seed({String myRole = 'owner'}) async {
    await store.replaceCurrencies([
      for (final code in ['EUR', 'CHF'])
        CurrencyResponse(
          (b) => b
            ..code = code
            ..minorUnits = 2,
        ),
    ]);
    await store.applyPull(
      pullOf(
        pullJson(
          group: groupJson(
            members: [
              memberJson(alice, 'Alice', role: myRole),
              memberJson(bruno, 'Bruno'),
            ],
          ),
          expenses: [
            expenseJson(uuid(10)),
            {
              ...expenseJson(
                uuid(11),
                title: 'Museum',
                spentOn: '2026-11-13',
                payer: bruno,
              ),
              'createdBy': bruno,
            },
          ],
          complete: true,
        ),
      ),
    );
  }

  setUp(() {
    db = memoryDatabase();
    store = SyncStore(db);
    sync = FakeSyncController(() async {});
  });
  tearDown(() => db.close());

  Future<void> pumpGroup(WidgetTester tester) async {
    await tester.pumpApp(
      GroupPage(groupId: groupId),
      // Tall enough to build the whole form.
      size: const Size(400, 1800),
      overrides: [
        databaseProvider.overrideWithValue(db),
        signedIn,
        syncControllerProvider.overrideWith(() => sync),
        ecbRatesProvider.overrideWithValue(OfflineRates()),
      ],
    );
    await tester.pumpAndSettle();
  }

  Future<List<Map<String, Object?>>> outbox() async => [
    for (final row in await db.select(db.outbox).get())
      jsonDecode(row.body) as Map<String, Object?>,
  ];

  Finder field(String label) =>
      find.ancestor(of: find.text(label), matching: find.byType(TextField));

  testWidgets('records an expense offline and lists it at once', (
    tester,
  ) async {
    await seed();
    await pumpGroup(tester);

    await tester.tap(find.text('Eintragen'));
    await tester.pumpAndSettle();
    expect(find.text('Ausgabe erfassen'), findsOneWidget);

    await tester.enterText(field('Wofür?'), 'Gelato');
    await tester.enterText(field('Betrag'), '7,01');
    await tester.pumpAndSettle();
    // Split equally between both, the extra cent to the lower ID.
    expect(find.text('3,51\u00a0€'), findsOneWidget);
    expect(find.text('3,50\u00a0€'), findsOneWidget);

    await tester.tap(find.text('Speichern'));
    await tester.pumpAndSettle();

    expect(find.text('Ausgabe erfassen'), findsNothing);
    final [mutation] = await outbox();
    expect(mutation['type'], 'createExpense');
    expect(mutation['expense'], containsPair('title', 'Gelato'));
    expect(mutation['expense'], containsPair('amount', 701));
    expect(find.text('Gelato'), findsOneWidget);
    expect(find.byTooltip('Noch nicht übertragen'), findsOneWidget);
    expect(sync.syncs, 1);
  });

  testWidgets('records an expense that several members paid', (tester) async {
    await seed();
    await pumpGroup(tester);
    await tester.tap(find.text('Eintragen'));
    await tester.pumpAndSettle();

    await tester.enterText(field('Wofür?'), 'Abendessen');
    await tester.enterText(field('Betrag'), '90');
    await tester.tap(find.text('Mehrere haben bezahlt'));
    await tester.pumpAndSettle();
    // The one payer takes the whole amount, until others join.
    expect(find.widgetWithText(TextField, '90,00'), findsOneWidget);
    // The payers come before the split, which lists Bruno too.
    await tester.tap(find.widgetWithText(CheckboxListTile, 'Bruno').first);
    await tester.pumpAndSettle();
    expect(find.widgetWithText(TextField, '45,00'), findsNWidgets(2));
    await tester.enterText(find.widgetWithText(TextField, '45,00').first, '60');
    await tester.pumpAndSettle();
    expect(find.widgetWithText(TextField, '30,00'), findsOneWidget);
    // Switched off and on again, the payers stay.
    await tester.tap(find.text('Mehrere haben bezahlt'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mehrere haben bezahlt'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(TextField, '60'), findsOneWidget);
    expect(find.widgetWithText(TextField, '30,00'), findsOneWidget);

    await tester.tap(find.text('Speichern'));
    await tester.pumpAndSettle();

    expect(find.text('Ausgabe erfassen'), findsNothing);
    final [mutation] = await outbox();
    expect((mutation['expense']! as Map)['payers'], [
      {'memberId': alice, 'amount': 6000},
      {'memberId': bruno, 'amount': 3000},
    ]);
    expect(find.text('Du und Bruno habt bezahlt'), findsOneWidget);
    // Alice paid 60 € and her share is 45 €.
    expect(find.text('du bekommst 15,00 €'), findsOneWidget);
  });

  testWidgets('does not save while the split does not add up', (tester) async {
    await seed();
    await pumpGroup(tester);
    await tester.tap(find.text('Eintragen'));
    await tester.pumpAndSettle();

    await tester.enterText(field('Wofür?'), 'Taxi');
    await tester.enterText(field('Betrag'), '20');
    await tester.tap(find.text('Prozent'));
    await tester.pumpAndSettle();
    // Equal parts to begin with.
    expect(find.widgetWithText(TextField, '50'), findsNWidgets(2));

    // A typed value is locked, the open one takes the rest.
    await tester.enterText(find.widgetWithText(TextField, '50').first, '40');
    await tester.pumpAndSettle();
    expect(find.widgetWithText(TextField, '60'), findsOneWidget);
    expect(find.byIcon(Icons.lock), findsOneWidget);

    // With the other locked too, what is open shows.
    await tester.tap(find.byIcon(Icons.lock_open_outlined));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, '40'), '30');
    await tester.pumpAndSettle();
    expect(find.widgetWithText(TextField, '60'), findsOneWidget);
    expect(find.text('Noch 10 % offen.'), findsOneWidget);

    // When the locked values take everything, it says who gets nothing.
    await tester.tap(find.byIcon(Icons.lock).last);
    await tester.pumpAndSettle();
    expect(find.widgetWithText(TextField, '70'), findsOneWidget);
    await tester.enterText(find.widgetWithText(TextField, '30'), '100');
    await tester.pumpAndSettle();
    expect(find.widgetWithText(TextField, '0'), findsOneWidget);
    expect(find.textContaining('bleibt nichts übrig'), findsOneWidget);

    await tester.tap(find.text('Speichern'));
    await tester.pumpAndSettle();
    expect(find.text('Ausgabe erfassen'), findsOneWidget);
    expect(await outbox(), isEmpty);
  });

  testWidgets('says what is missing', (tester) async {
    await seed();
    await pumpGroup(tester);
    await tester.tap(find.text('Eintragen'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Speichern'));
    await tester.pumpAndSettle();

    expect(find.text('Der Titel braucht 1 bis 200 Zeichen.'), findsOneWidget);
    expect(
      find.textContaining('Gib einen Betrag über null ein'),
      findsOneWidget,
    );
    expect(await outbox(), isEmpty);
  });

  testWidgets('changes and deletes an expense', (tester) async {
    await seed();
    await pumpGroup(tester);

    await tester.tap(find.text('Pizza'));
    await tester.pumpAndSettle();
    expect(find.text('Ausgabe bearbeiten'), findsOneWidget);
    expect(field('Betrag'), findsOneWidget);
    expect(find.widgetWithText(TextField, '40,00'), findsOneWidget);

    await tester.enterText(field('Wofür?'), 'Pizza und Wein');
    await tester.tap(find.text('Speichern'));
    await tester.pumpAndSettle();
    expect(find.text('Pizza und Wein'), findsOneWidget);

    await tester.tap(find.text('Pizza und Wein'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Löschen'));
    await tester.pumpAndSettle();
    expect(find.textContaining('für alle in der Gruppe gelöscht'), findsOne);
    await tester.tap(find.widgetWithText(FilledButton, 'Löschen'));
    await tester.pumpAndSettle();

    expect(find.text('Pizza und Wein'), findsNothing);
    final mutations = await outbox();
    expect(
      [for (final m in mutations) m['type']],
      ['updateExpense', 'deleteExpense'],
    );
    expect(mutations.first['expense'], containsPair('version', 1));
  });

  testWidgets('drops a category deleted meanwhile', (tester) async {
    await seed();
    // The category is gone, e.g. deleted on another device.
    await (db.update(db.expenses)..where((e) => e.id.equals(uuid(10)))).write(
      ExpensesCompanion(categoryId: Value(uuid(99))),
    );
    await pumpGroup(tester);

    await tester.tap(find.text('Pizza'));
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byType(DropdownButtonFormField<String?>),
        matching: find.text('Ohne Kategorie'),
      ),
      findsOneWidget,
    );
    await tester.tap(find.text('Speichern'));
    await tester.pumpAndSettle();

    final expense = (await outbox()).single['expense']! as Map;
    expect(expense['categoryId'], isNull);
  });

  testWidgets('shows what others recorded and paid without changing it', (
    tester,
  ) async {
    await seed(myRole: 'member');
    await pumpGroup(tester);

    await tester.tap(find.text('Museum'));
    await tester.pumpAndSettle();

    expect(find.text('Ausgabe'), findsWidgets);
    expect(
      find.textContaining('wer die Ausgabe erfasst oder bezahlt hat'),
      findsOne,
    );
    expect(find.text('Speichern'), findsNothing);
    expect(find.byTooltip('Löschen'), findsNothing);
  });

  testWidgets('records a payment', (tester) async {
    await seed();
    await pumpGroup(tester);

    await tester.tap(find.text('Eintragen'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Zahlung'));
    await tester.pumpAndSettle();
    expect(find.text('Zahlung erfassen'), findsWidgets);

    await tester.enterText(field('Betrag'), '15');
    await tester.tap(find.text('Speichern'));
    await tester.pumpAndSettle();

    final [mutation] = await outbox();
    expect(mutation['type'], 'createPayment');
    expect(mutation['payment'], containsPair('fromMemberId', alice));
    expect(mutation['payment'], containsPair('toMemberId', bruno));
    expect(mutation['payment'], containsPair('amount', 1500));
    expect(find.text('Du'), findsOneWidget);
  });
}
