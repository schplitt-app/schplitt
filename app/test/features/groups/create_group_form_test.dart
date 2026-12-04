import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:schplitt/core/db/app_database.dart';
import 'package:schplitt/features/groups/data/groups_repository.dart';
import 'package:schplitt/features/groups/presentation/create_group_form.dart';

import '../../helpers/pump_app.dart';
import '../../helpers/sync_fixtures.dart';

void main() {
  late AppDatabase db;

  setUp(() => db = memoryDatabase());
  tearDown(() => db.close());

  Future<void> openForm(WidgetTester tester) async {
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (context, _) => Scaffold(
            body: TextButton(
              onPressed: () => showCreateGroup(context),
              child: const Text('open'),
            ),
          ),
        ),
        GoRoute(
          path: '/groups/:id',
          builder: (_, _) => const Scaffold(body: Text('group')),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpRouterApp(
      router,
      overrides: [
        databaseProvider.overrideWithValue(db),
        minorUnitsProvider.overrideWith(
          (ref) => Stream.value(const {'CHF': 2, 'EUR': 2, 'JPY': 0}),
        ),
      ],
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), 'Hütte');
  }

  Finder currencyField() => find.descendant(
    of: find.byType(DropdownMenu<String>),
    matching: find.byType(TextField),
  );

  Future<String?> storedCurrency() async =>
      (await db.select(db.groups).getSingleOrNull())?.baseCurrency;

  testWidgets('takes a currency typed without picking it', (tester) async {
    await openForm(tester);
    await tester.enterText(currencyField(), 'chf');
    await tester.tap(find.text('Gruppe anlegen').last);
    await tester.pumpAndSettle();

    expect(find.text('group'), findsOneWidget);
    expect(await storedCurrency(), 'CHF');
  });

  testWidgets('refuses a currency it does not know', (tester) async {
    await openForm(tester);
    await tester.enterText(currencyField(), 'EURCHF');
    await tester.tap(find.text('Gruppe anlegen').last);
    await tester.pumpAndSettle();

    expect(find.text('Wähle eine Währung aus der Liste.'), findsOneWidget);
    expect(await storedCurrency(), isNull);
  });
}
