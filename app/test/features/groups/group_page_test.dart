import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:schplitt/core/db/app_database.dart';
import 'package:schplitt/core/sync/mutation.dart';
import 'package:schplitt/core/sync/sync_controller.dart';
import 'package:schplitt/core/sync/sync_store.dart';
import 'package:schplitt/features/groups/presentation/group_page.dart';
import 'package:schplitt/features/groups/presentation/groups_page.dart';

import '../../helpers/fake_sync.dart';
import '../../helpers/fakes.dart' as fakes;
import '../../helpers/pump_app.dart';
import '../../helpers/sync_fixtures.dart';

void main() {
  late AppDatabase db;
  late SyncStore store;

  setUp(() async {
    db = memoryDatabase();
    store = SyncStore(db);
    await store.replaceCurrencies([]);
    await store.applyPull(
      pullOf(
        pullJson(
          categories: [
            {'id': uuid(50), 'key': 'restaurants', 'version': 1},
          ],
          expenses: [
            expenseJson(uuid(10)),
            expenseJson(
              uuid(11),
              title: 'Museum',
              spentOn: '2026-11-13',
              amount: 3000,
              currency: 'CHF',
              baseAmount: 1600,
              payer: bruno,
            ),
          ],
          payments: [paymentJson(uuid(20))],
          complete: true,
        ),
      ),
    );
  });
  tearDown(() => db.close());

  Future<void> pumpGroup(
    WidgetTester tester, {
    Size? size,
    bool signedIn = true,
  }) async {
    await tester.pumpApp(
      size == null
          ? GroupPage(groupId: groupId)
          : GroupsPage(selectedGroupId: groupId),
      size: size ?? const Size(400, 800),
      overrides: [
        databaseProvider.overrideWithValue(db),
        if (signedIn) fakes.signedIn,
        syncControllerProvider.overrideWith(
          () => FakeSyncController(() async {}),
        ),
      ],
    );
    await tester.pumpAndSettle();
  }

  testWidgets('lists expenses and payments by day, newest first', (
    tester,
  ) async {
    await pumpGroup(tester);

    expect(find.text('Rom 2027'), findsOneWidget);
    final days = [
      for (final day in ['15. November', '14. November', '13. November'])
        tester.getTopLeft(find.textContaining(day)).dy,
    ];
    expect(days, orderedEquals([...days]..sort()));

    // The user paid 40 € and shares half.
    expect(find.text('Pizza'), findsOneWidget);
    expect(find.text('Du hast bezahlt'), findsOneWidget);
    expect(find.text('du bekommst 20,00\u00A0€'), findsOneWidget);
    // Bruno paid in francs; the user shares half of the euros.
    expect(find.text('Bruno hat bezahlt'), findsOneWidget);
    expect(find.text('bezahlt in 30,00\u00A0CHF'), findsOneWidget);
    expect(find.text('dein Anteil 8,00\u00A0€'), findsOneWidget);
    // Bruno paid the user back.
    expect(find.text('Bruno'), findsOneWidget);
    expect(find.text('Du'), findsOneWidget);
    expect(find.text('15,00\u00A0€'), findsOneWidget);
  });

  testWidgets('marks entries with changes not yet sent', (tester) async {
    await store.enqueue(
      Mutation.deleteExpense(groupId: groupId, expenseId: uuid(10), version: 1),
    );
    await pumpGroup(tester);

    expect(find.byTooltip('Noch nicht übertragen'), findsOneWidget);
  });

  testWidgets('offers to apply a refused change again', (tester) async {
    final mutation = Mutation.deleteExpense(
      groupId: groupId,
      expenseId: uuid(10),
      version: 1,
    );
    await store.enqueue(mutation);
    await store.settle(await store.nextBatch(100), {
      mutation.id: const Refused(status: 409, code: 'version_conflict'),
    });
    await pumpGroup(tester);

    expect(find.text('Nicht übertragen'), findsOneWidget);
    expect(find.textContaining('inzwischen geändert'), findsOneWidget);

    await tester.tap(find.text('Erneut anwenden'));
    await tester.pumpAndSettle();

    expect(find.text('Nicht übertragen'), findsNothing);
    final queued = Mutation.fromJson((await store.nextBatch(100)).single.body);
    expect(queued.type, MutationType.deleteExpense);
  });

  testWidgets('a change refused for another reason can only be discarded', (
    tester,
  ) async {
    final mutation = Mutation.deleteExpense(
      groupId: groupId,
      expenseId: uuid(10),
      version: 1,
    );
    await store.enqueue(mutation);
    await store.settle(await store.nextBatch(100), {
      mutation.id: const Refused(status: 403, code: 'forbidden'),
    });
    await pumpGroup(tester);

    expect(find.textContaining('Berechtigung'), findsOneWidget);
    expect(find.text('Erneut anwenden'), findsNothing);

    await tester.tap(find.text('Verwerfen'));
    await tester.pumpAndSettle();

    expect(find.text('Nicht übertragen'), findsNothing);
  });

  testWidgets('searches the entries and clears the search', (tester) async {
    await pumpGroup(tester);

    await tester.enterText(find.byType(TextField), 'MUS');
    await tester.pumpAndSettle();
    expect(find.text('Museum'), findsOneWidget);
    expect(find.text('Pizza'), findsNothing);
    expect(find.text('Bruno'), findsNothing);

    await tester.enterText(find.byType(TextField), 'Oper');
    await tester.pumpAndSettle();
    expect(find.textContaining('Nichts gefunden'), findsOneWidget);

    await tester.tap(find.byTooltip('Suche leeren'));
    await tester.pumpAndSettle();
    expect(find.text('Pizza'), findsOneWidget);
    expect(find.text('Museum'), findsOneWidget);
  });

  testWidgets('filters by category, counts the filter and resets it', (
    tester,
  ) async {
    await pumpGroup(tester);

    await tester.tap(find.text('Filter'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Alle Kategorien'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ohne Kategorie').last);
    await tester.pumpAndSettle();

    // Payments have no category.
    expect(find.text('Pizza'), findsOneWidget);
    expect(find.text('Bruno'), findsNothing);
    expect(find.bySemanticsLabel('1 aktiv'), findsOneWidget);

    await tester.tap(find.text('Filter zurücksetzen'));
    await tester.pumpAndSettle();
    expect(find.text('Bruno'), findsOneWidget);
    expect(find.text('Alle Kategorien'), findsOneWidget);
    expect(find.bySemanticsLabel('1 aktiv'), findsNothing);
  });

  testWidgets('keeps the search while another tab shows', (tester) async {
    await pumpGroup(tester);

    await tester.enterText(find.byType(TextField), 'museum');
    // Submitting ends the editing, which otherwise keeps the tab alive.
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Statistik'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ausgaben'));
    await tester.pumpAndSettle();

    expect(find.text('Museum'), findsOneWidget);
    expect(find.text('Pizza'), findsNothing);
  });

  testWidgets('shows the group next to the list on wide screens', (
    tester,
  ) async {
    await pumpGroup(tester, size: const Size(1200, 800));

    expect(find.text('Deine Gruppen'), findsOneWidget);
    expect(find.text('Pizza'), findsOneWidget);
    expect(find.byType(BackButton), findsNothing);
  });

  testWidgets('signed out, a server group asks to sign in', (tester) async {
    await pumpGroup(tester, signedIn: false);

    expect(
      find.text('Melde dich an, um diese Gruppe zu sehen.'),
      findsOneWidget,
    );
    expect(find.text('Pizza'), findsNothing);
    expect(find.byIcon(Icons.settings_outlined), findsNothing);
  });
}
