import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:schplitt/app.dart';
import 'package:schplitt/core/auth/auth_controller.dart';
import 'package:schplitt/core/auth/authenticator.dart';
import 'package:schplitt/core/auth/token_store.dart';
import 'package:schplitt/core/db/app_database.dart';
import 'package:schplitt/core/router.dart';
import 'package:schplitt/core/settings/device_settings.dart';
import 'package:schplitt/core/settings/server_url.dart';
import 'package:schplitt/core/sync/receipt_files.dart';
import 'package:schplitt/core/sync/sync_controller.dart';
import 'package:schplitt/features/account/presentation/account_page.dart';
import 'package:schplitt/features/auth/presentation/sign_in_page.dart';
import 'package:schplitt/features/groups/presentation/groups_page.dart';
import 'package:schplitt/features/invites/data/opened_invite.dart';
import 'package:schplitt/features/invites/presentation/invite_page.dart';
import 'package:schplitt/features/server_setup/presentation/server_setup_page.dart';

import '../helpers/fake_sync.dart';
import '../helpers/fakes.dart';
import '../helpers/sync_fixtures.dart';

/// A sign-in that runs until [attempt] completes.
class _WaitingAuthController extends AuthController {
  final attempt = Completer<void>();

  @override
  Future<void> signIn() => attempt.future;
}

/// Android's back and the arrow in the app's own router, signed out.
void main() {
  late ProviderContainer container;

  Future<void> start(
    WidgetTester tester, {
    required bool guest,
    bool server = true,
    AuthController? auth,
  }) async {
    final db = memoryDatabase();
    final settings = MemoryDeviceSettingsStore();
    await settings.write(
      DeviceSettings(guestName: guest ? 'Ich' : null, language: 'de'),
    );
    container = ProviderContainer(
      retry: (_, _) => null,
      overrides: [
        serverUrlStoreProvider.overrideWithValue(
          InMemoryServerUrlStore(server ? testServer : null),
        ),
        deviceSettingsStoreProvider.overrideWithValue(settings),
        tokenStoreProvider.overrideWithValue(InMemoryTokenStore()),
        initialSessionProvider.overrideWithValue(null),
        if (auth != null) authControllerProvider.overrideWith(() => auth),
        databaseProvider.overrideWithValue(db),
        receiptFilesProvider.overrideWithValue(noReceiptFiles()),
        syncControllerProvider.overrideWith(
          () => FakeSyncController(() async {}),
        ),
        incomingLinksProvider.overrideWithValue(const Stream.empty()),
      ],
    );
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox());
      container.dispose();
      await tester.pump(const Duration(seconds: 1));
      await db.close();
    });
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const SchplittApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  /// Sends the system's back; returns whether the app stayed open.
  Future<bool> back(WidgetTester tester) async {
    final handled = await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    return handled;
  }

  Future<void> arrow(WidgetTester tester) async {
    await tester.tap(find.byType(BackButtonIcon));
    await tester.pumpAndSettle();
  }

  testWidgets('a guest leaves the sign-in for the page before', (tester) async {
    await start(tester, guest: true);
    expect(find.byType(GroupsPage), findsOneWidget);
    await tester.tap(find.text('Anmelden'));
    await tester.pumpAndSettle();
    expect(find.byType(SignInPage), findsOneWidget);
    expect(await back(tester), isTrue);
    expect(find.byType(GroupsPage), findsOneWidget);

    await tester.tap(find.text('Konto'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mit Server verbinden'));
    await tester.pumpAndSettle();
    expect(find.byType(SignInPage), findsOneWidget);
    await arrow(tester);
    expect(find.byType(AccountPage), findsOneWidget);

    // On through the tab, and only the groups leave the app.
    expect(await back(tester), isTrue);
    expect(find.byType(GroupsPage), findsOneWidget);
    expect(await back(tester), isFalse);
  });

  testWidgets('a running sign-in keeps its page', (tester) async {
    final auth = _WaitingAuthController();
    await start(tester, guest: true, auth: auth);
    await tester.tap(find.text('Anmelden'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Anmelden'));
    await tester.pump();

    expect(await tester.binding.handlePopRoute(), isTrue);
    await tester.tap(find.byType(BackButtonIcon));
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(SignInPage), findsOneWidget);

    auth.attempt.completeError(const SignInCancelledException());
    await tester.pumpAndSettle();
    expect(await back(tester), isTrue);
    expect(find.byType(GroupsPage), findsOneWidget);
  });

  testWidgets('the setup leads back to the sign-in, which leaves the app', (
    tester,
  ) async {
    await start(tester, guest: false);
    expect(find.byType(SignInPage), findsOneWidget);
    expect(find.byType(BackButtonIcon), findsNothing);
    await tester.tap(find.text('Server wechseln'));
    await tester.pumpAndSettle();
    expect(find.byType(ServerSetupPage), findsOneWidget);

    await arrow(tester);

    expect(find.byType(SignInPage), findsOneWidget);
    expect(await back(tester), isFalse);
  });

  testWidgets('the setup on first start leaves the app', (tester) async {
    await start(tester, guest: false, server: false);
    expect(find.byType(ServerSetupPage), findsOneWidget);
    expect(find.byType(BackButtonIcon), findsNothing);
    expect(await back(tester), isFalse);
  });

  for (final (name, guest, server, page) in [
    ('the groups in guest mode', true, true, GroupsPage),
    ('the sign-in', false, true, SignInPage),
    ('the setup without a server', false, false, ServerSetupPage),
  ]) {
    testWidgets('an invite leads back to $name', (tester) async {
      await start(tester, guest: guest, server: server);
      container.read(openedInviteProvider.notifier).open(null);
      container.read(routerProvider).go(Routes.invite);
      await tester.pumpAndSettle();
      expect(find.byType(InvitePage), findsOneWidget);

      expect(await back(tester), isTrue);

      expect(find.byType(page), findsOneWidget);
      expect(container.read(openedInviteProvider), isNull);
    });
  }
}
