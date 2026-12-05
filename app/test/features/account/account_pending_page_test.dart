import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:schplitt/core/sync/sync_controller.dart';
import 'package:schplitt/features/account/data/account_repository.dart';
import 'package:schplitt/features/account/presentation/account_pending_page.dart';
import 'package:schplitt/features/legal/data/legal_links.dart';
import 'package:schplitt_api/schplitt_api.dart';

import '../../helpers/fake_sync.dart';
import '../../helpers/fakes.dart';
import '../../helpers/pump_app.dart';

MeResponse alice({required bool approved}) => MeResponse(
  (b) => b
    ..id = '00000000-0000-7000-8000-000000000001'
    ..displayName = 'Alice'
    ..locale = 'de'
    ..defaultCurrency = 'EUR'
    ..approved = approved
    ..admin = false,
);

void main() {
  late bool approved;
  late FakeSyncController sync;

  setUp(() {
    approved = false;
    sync = FakeSyncController(() async {});
  });

  Future<void> pumpGate(WidgetTester tester, {bool withAccount = true}) async {
    await tester.pumpApp(
      const AccountApprovalGate(child: Text('Gruppen')),
      overrides: [
        if (withAccount) signedIn,
        meProvider.overrideWith((ref) async => alice(approved: approved)),
        legalLinksProvider.overrideWith(
          (ref) async => LegalLinks.from(LegalLinksResponse()),
        ),
        syncControllerProvider.overrideWith(() => sync),
      ],
    );
    await tester.pumpAndSettle();
  }

  testWidgets('a waiting account sees only that it waits', (tester) async {
    await pumpGate(tester);

    expect(find.text('Dein Konto wartet auf Freigabe'), findsOneWidget);
    expect(find.text('Gruppen'), findsNothing);
  });

  testWidgets('checking again lets an approved account in and syncs', (
    tester,
  ) async {
    await pumpGate(tester);

    approved = true;
    await tester.tap(find.text('Erneut prüfen'));
    await tester.pumpAndSettle();

    expect(find.text('Gruppen'), findsOneWidget);
    expect(sync.syncs, 1);
  });

  testWidgets('approved accounts see the app', (tester) async {
    approved = true;
    await pumpGate(tester);

    expect(find.text('Gruppen'), findsOneWidget);
  });

  testWidgets('without an account, the app stays as it is', (tester) async {
    await pumpGate(tester, withAccount: false);

    expect(find.text('Gruppen'), findsOneWidget);
  });
}
