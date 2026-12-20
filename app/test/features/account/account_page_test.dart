import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:schplitt/core/api/api_client.dart';
import 'package:schplitt/core/api/bearer_token_interceptor.dart';
import 'package:schplitt/core/auth/auth_config_client.dart';
import 'package:schplitt/core/auth/auth_controller.dart';
import 'package:schplitt/core/auth/authenticator.dart';
import 'package:schplitt/core/auth/token_store.dart';
import 'package:schplitt/core/db/app_database.dart';
import 'package:schplitt/core/push/device_registration.dart';
import 'package:schplitt/core/push/push_platform.dart';
import 'package:schplitt/core/settings/device_settings.dart';
import 'package:schplitt/core/settings/server_url.dart';
import 'package:schplitt/core/sync/receipt_files.dart';
import 'package:schplitt/core/sync/sync_controller.dart';
import 'package:schplitt/core/sync/sync_store.dart';
import 'package:schplitt/core/theme/accent_palette.dart';
import 'package:schplitt/features/account/presentation/account_page.dart';
import 'package:schplitt/features/groups/data/groups_repository.dart';
import 'package:schplitt/features/security/presentation/security_page.dart';

import '../../helpers/fake_http.dart';
import '../../helpers/fake_push.dart';
import '../../helpers/fake_sync.dart';
import '../../helpers/fakes.dart';
import '../../helpers/pump_app.dart';
import '../../helpers/sync_fixtures.dart';

void main() {
  late AppDatabase db;
  late FakeHttp http;
  late FakeSyncController sync;
  late Map<String, Object?> me;
  late ResponseBody Function(RequestOptions) patchAnswer;
  late Map<String, Object?> deletion;
  late ResponseBody Function() deleteAnswer;
  late FakeAuthenticator authenticator;
  late InMemoryTokenStore tokens;
  late Map<String, Object?> authConfig;

  /// `null`: the server cannot tell.
  List<Object?>? passkeys;

  Map<String, Object?>? methods;
  List<Object?>? linkedAccounts;
  late ResponseBody Function() unlinkAnswer;

  setUp(() {
    db = memoryDatabase();
    addTearDown(db.close);
    sync = FakeSyncController(() async {});
    me = {
      'id': alice,
      'displayName': 'Alice',
      'email': 'alice@example.com',
      'locale': 'de',
      'defaultCurrency': 'EUR',
      'approved': true,
      'admin': false,
    };
    patchAnswer = (options) {
      me = {...me, ...(options.data as Map<String, Object?>)};
      return jsonResponse(me);
    };
    deletion = {
      'deletedGroups': [
        {'id': groupId, 'name': 'Rom'},
      ],
      'blockingGroups': <Object?>[],
      'providerAccount': false,
    };
    deleteAnswer = () => jsonResponse({'providerAccount': false});
    passkeys = null;
    methods = null;
    linkedAccounts = null;
    unlinkAnswer = () => jsonResponse(null, status: 204);
    authConfig = {
      'issuer': 'https://auth.example/realms/schplitt',
      'clientId': 'schplitt-app',
      'scopes': ['openid'],
      'resourceIndicator': false,
    };
    authenticator = FakeAuthenticator();
    tokens = InMemoryTokenStore(sessionExpiringAt(DateTime.utc(2100)));
    http = FakeHttp(
      (options) => switch ((options.method, options.path)) {
        ('GET', '/api/v1/auth-config') => jsonResponse(authConfig),
        ('GET', '/api/v1/me/passkeys') when passkeys != null => jsonResponse(
          passkeys,
        ),
        ('GET', '/api/v1/me/sign-in-methods') when methods != null =>
          jsonResponse(methods),
        ('GET', '/api/v1/me/linked-accounts') when linkedAccounts != null =>
          jsonResponse(linkedAccounts),
        ('DELETE', '/api/v1/me/linked-accounts/google') => unlinkAnswer(),
        ('GET', '/api/v1/me') => jsonResponse(me),
        ('GET', '/api/v1/me/deletion') => jsonResponse(deletion),
        ('DELETE', '/api/v1/me') => deleteAnswer(),
        ('PATCH', '/api/v1/me') => patchAnswer(options),
        _ => jsonResponse({'code': 'not_found'}, status: 404),
      },
    );
  });

  Future<DeviceSettingsStore> pumpPage(WidgetTester tester) async {
    final settings = MemoryDeviceSettingsStore();
    await SyncStore(db).replaceCurrencies([]);
    await tester.pumpApp(
      const AccountPage(),
      size: const Size(400, 1600),
      overrides: [
        apiProvider.overrideWithValue(fakeApi(http)),
        databaseProvider.overrideWithValue(db),
        serverUrlStoreProvider.overrideWithValue(
          InMemoryServerUrlStore(Uri.parse('https://schplitt.example')),
        ),
        minorUnitsProvider.overrideWith(
          (ref) => Stream.value({'CHF': 2, 'EUR': 2, 'JPY': 0}),
        ),
        syncControllerProvider.overrideWith(() => sync),
        pushPlatformProvider.overrideWithValue(FakePushPlatform()),
        pushDeviceStoreProvider.overrideWithValue(InMemoryPushDeviceStore()),
        deviceSettingsStoreProvider.overrideWithValue(settings),
        authConfigClientProvider.overrideWithValue(AuthConfigClient(http)),
        authenticatorProvider.overrideWithValue(authenticator),
        tokenStoreProvider.overrideWithValue(tokens),
        initialSessionProvider.overrideWithValue(tokens.session),
        receiptFilesProvider.overrideWithValue(noReceiptFiles()),
      ],
    );
    await tester.pumpAndSettle();
    return settings;
  }

  List<Object?> patches() => [
    for (final request in http.requests)
      if (request.method == 'PATCH') request.data,
  ];

  testWidgets('hides passkeys if the server does not offer them', (
    tester,
  ) async {
    await pumpPage(tester);
    expect(find.text('Sicherheit'), findsNothing);
    expect(find.textContaining('Welche Passkeys du hast'), findsNothing);
  });

  testWidgets('adds a passkey and says how it went', (tester) async {
    authConfig['addPasskeyParameters'] = {'kc_action': 'add'};
    await pumpPage(tester);
    await tester.tap(find.text('Sicherheit'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Welche Passkeys du hast'), findsOneWidget);

    await tester.tap(find.text('Passkey hinzufügen'));
    await tester.pumpAndSettle();
    expect(authenticator.accountRequests, [
      {'kc_action': 'add'},
    ]);
    expect(find.textContaining('Passkey hinzugefügt.'), findsOneWidget);
    expect(tokens.session?.accessToken, isNotNull);

    ScaffoldMessenger.of(tester.element(find.byType(SecurityPage)))
        .clearSnackBars();
    await tester.pumpAndSettle();
    authenticator.accountError = const SignInCancelledException();
    await tester.tap(find.text('Passkey hinzufügen'));
    await tester.pumpAndSettle();
    expect(find.text('Es wurde kein Passkey hinzugefügt.'), findsOneWidget);

    ScaffoldMessenger.of(tester.element(find.byType(SecurityPage)))
        .clearSnackBars();
    await tester.pumpAndSettle();
    // Not an exception of ours: still says that it failed.
    authenticator.accountError = const FormatException();
    await tester.tap(find.text('Passkey hinzufügen'));
    await tester.pumpAndSettle();
    expect(find.textContaining('konnte nicht hinzugefügt'), findsOneWidget);
  });

  testWidgets('changes password, address and authenticator apps', (
    tester,
  ) async {
    authConfig.addAll({
      'changePasswordParameters': {'kc_action': 'password'},
      'changeEmailParameters': {'kc_action': 'email'},
      'addTotpParameters': {'kc_action': 'totp'},
    });
    methods = {
      'hasPassword': false,
      'totpApps': [
        {
          'id': '1',
          'name': 'Aegis',
          'createdAt': null,
          'deletionParameters': {'kc_action': 'delete:1'},
        },
      ],
    };
    await pumpPage(tester);
    await tester.scrollUntilVisible(find.text('Sicherheit'), 100);
    await tester.tap(find.text('Sicherheit'));
    await tester.pumpAndSettle();

    Future<void> expectMessage(Finder button, String message) async {
      await tester.scrollUntilVisible(
        button,
        100,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.tap(button);
      await tester.pumpAndSettle();
      expect(find.textContaining(message), findsOneWidget);
      ScaffoldMessenger.of(tester.element(find.byType(SecurityPage)))
          .clearSnackBars();
      await tester.pumpAndSettle();
    }

    // The account has none yet.
    await expectMessage(
      find.text('Passwort festlegen'),
      'Dein neues Passwort gilt',
    );
    await expectMessage(find.byTooltip('Aegis löschen'), 'App entfernt.');
    authenticator.accountError = const OtherAccountException();
    await expectMessage(find.text('App einrichten'), 'für ein anderes Konto');
    // The way out touches only the browser, not what the app has stored.
    final signOut = find.text('Im Browser abmelden');
    await tester.scrollUntilVisible(
      signOut,
      -100,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(signOut);
    await tester.pumpAndSettle();
    expect(authenticator.browserSignOuts, 1);
    expect(authenticator.signOuts, 0);
    expect(signOut, findsNothing);
    // The provider sends the mail and stays open until it is closed.
    authenticator.accountError = const SignInCancelledException();
    await expectMessage(
      find.text('Adresse ändern'),
      'öffne den Link in der Mail',
    );
    expect(authenticator.accountRequests, [
      {'kc_action': 'password'},
      {'kc_action': 'delete:1'},
      {'kc_action': 'totp'},
      {'kc_action': 'email'},
    ]);
    expect(find.text('Passkeys'), findsNothing);
  });

  testWidgets('links an account and unlinks one after a new sign-in', (
    tester,
  ) async {
    authConfig['changePasswordParameters'] = {'kc_action': 'password'};
    Map<String, Object?> account(String provider, {required bool linked}) => {
      'provider': provider,
      'name': provider.toUpperCase(),
      'linked': linked,
      'account': linked ? 'alice@$provider.example' : null,
      'canUnlink': linked,
      'linkParameters': {'kc_action': 'link:$provider'},
      'unlinkParameters': {'max_age': '300'},
    };
    linkedAccounts = [
      account('google', linked: true),
      account('github', linked: false),
    ];
    await pumpPage(tester);
    await tester.scrollUntilVisible(find.text('Sicherheit'), 100);
    await tester.tap(find.text('Sicherheit'));
    await tester.pumpAndSettle();
    expect(find.text('alice@google.example'), findsOneWidget);

    await tester.tap(find.text('Verknüpfen'));
    await tester.pumpAndSettle();
    expect(authenticator.accountRequests, [
      {'kc_action': 'link:github'},
    ]);

    Iterable<RequestOptions> unlinks() =>
        http.requests.where((request) => request.method == 'DELETE');
    Future<void> unlink() async {
      ScaffoldMessenger.of(tester.element(find.byType(SecurityPage)))
          .clearSnackBars();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Trennen'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Trennen'));
      await tester.pumpAndSettle();
    }

    // Somebody else signed in: their token must not unlink anything.
    authenticator.accountError = const OtherAccountException();
    await unlink();
    expect(unlinks(), isEmpty);
    expect(
      find.textContaining('Es wurde nichts geändert, weil'),
      findsOneWidget,
    );

    authenticator.accountError = null;
    unlinkAnswer = () =>
        jsonResponse({'code': 'last_sign_in_method'}, status: 409);
    await unlink();
    expect(
      find.textContaining('Deine einzige Anmeldemöglichkeit.'),
      findsOneWidget,
    );

    unlinkAnswer = () => jsonResponse(null, status: 204);
    await unlink();
    expect(authenticator.accountRequests.last, {'max_age': '300'});
    expect(
      unlinks().last.extra[BearerTokenInterceptor.tokenKey],
      'fresh-token',
    );
    expect(find.text('Konto getrennt.'), findsOneWidget);
  });

  testWidgets('lists the passkeys and deletes one at the provider', (
    tester,
  ) async {
    authConfig['addPasskeyParameters'] = {'kc_action': 'add'};
    passkeys = [
      {
        'id': groupId,
        'name': 'Handy',
        'createdAt': '2026-12-19T12:00:00Z',
        'deletionParameters': {'kc_action': 'delete:1'},
      },
    ];
    await pumpPage(tester);
    await tester.tap(find.text('Sicherheit'));
    await tester.pumpAndSettle();
    expect(find.text('Handy'), findsOneWidget);
    expect(find.text('Hinzugefügt am 19. Dez. 2026'), findsOneWidget);
    expect(find.textContaining('Welche Passkeys du hast'), findsNothing);

    // Cancelled at the provider: it stays.
    authenticator.accountError = const SignInCancelledException();
    await tester.tap(find.byTooltip('Handy löschen'));
    await tester.pumpAndSettle();
    expect(find.text('Es wurde kein Passkey gelöscht.'), findsOneWidget);
    expect(find.text('Handy'), findsOneWidget);

    ScaffoldMessenger.of(tester.element(find.byType(SecurityPage)))
        .clearSnackBars();
    await tester.pumpAndSettle();
    // Perhaps the browser is signed in with another account.
    for (final error in const [
      SignInFailedException(unavailable: false),
      // As AppAuth reports some failures.
      FormatException(),
    ]) {
      authenticator.accountError = error;
      await tester.tap(find.byTooltip('Handy löschen'));
      await tester.pumpAndSettle();
      expect(find.text('Im Browser abmelden'), findsOneWidget);
      await tester.tap(find.text('Im Browser abmelden'));
      await tester.pumpAndSettle();
      expect(find.text('Im Browser abmelden'), findsNothing);
      ScaffoldMessenger.of(tester.element(find.byType(SecurityPage)))
          .clearSnackBars();
      await tester.pumpAndSettle();
    }
    authenticator.accountError = null;
    passkeys = [];
    await tester.tap(find.byTooltip('Handy löschen'));
    await tester.pumpAndSettle();
    expect(authenticator.accountRequests.last, {'kc_action': 'delete:1'});
    expect(find.textContaining('Passkey gelöscht.'), findsOneWidget);
    expect(find.text('Handy'), findsNothing);
  });

  testWidgets('changes the name and syncs', (tester) async {
    await pumpPage(tester);
    expect(find.text('Alice · EUR'), findsOneWidget);

    await tester.tap(find.text('Profil'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), '  Ali ');
    await tester.tap(find.text('Speichern'));
    await tester.pumpAndSettle();

    expect(patches(), [
      {'displayName': 'Ali'},
    ]);
    expect(find.text('Profil gespeichert'), findsOneWidget);
    expect(find.text('Ali · EUR'), findsOneWidget);
    expect(sync.syncs, 1);
  });

  testWidgets('changes only the default currency', (tester) async {
    await pumpPage(tester);

    await tester.tap(find.text('Profil'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(DropdownMenu<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('CHF').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Speichern'));
    await tester.pumpAndSettle();

    expect(patches(), [
      {'defaultCurrency': 'CHF'},
    ]);
    expect(find.text('Alice · CHF'), findsOneWidget);
    expect(sync.syncs, 0);
  });

  testWidgets('takes a currency typed without picking it', (tester) async {
    await pumpPage(tester);

    await tester.tap(find.text('Profil'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.descendant(
        of: find.byType(DropdownMenu<String>),
        matching: find.byType(TextField),
      ),
      'jpy',
    );
    await tester.tap(find.text('Speichern'));
    await tester.pumpAndSettle();

    expect(patches(), [
      {'defaultCurrency': 'JPY'},
    ]);
  });

  testWidgets('refuses a currency it does not know', (tester) async {
    await pumpPage(tester);

    await tester.tap(find.text('Profil'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.descendant(
        of: find.byType(DropdownMenu<String>),
        matching: find.byType(TextField),
      ),
      'XYZ',
    );
    await tester.tap(find.text('Speichern'));
    await tester.pumpAndSettle();

    expect(find.text('Wähle eine Währung aus der Liste.'), findsOneWidget);
    expect(patches(), isEmpty);
  });

  testWidgets('sends nothing without a change', (tester) async {
    await pumpPage(tester);

    await tester.tap(find.text('Profil'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Speichern'));
    await tester.pumpAndSettle();

    expect(patches(), isEmpty);
    expect(find.text('Profil gespeichert'), findsNothing);
  });

  testWidgets('refuses an empty name and keeps a failure in the form', (
    tester,
  ) async {
    patchAnswer = (_) => jsonResponse({'code': 'internal'}, status: 500);
    await pumpPage(tester);

    await tester.tap(find.text('Profil'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), '   ');
    await tester.tap(find.text('Speichern'));
    await tester.pumpAndSettle();
    expect(find.text('Der Name braucht 1 bis 100 Zeichen.'), findsOneWidget);
    expect(patches(), isEmpty);

    await tester.enterText(find.byType(TextFormField), 'Ali');
    await tester.tap(find.text('Speichern'));
    await tester.pumpAndSettle();
    expect(patches(), hasLength(1));
    // Still open, with the reason.
    expect(find.byType(TextFormField), findsOneWidget);
    expect(find.text('Profil gespeichert'), findsNothing);
  });

  testWidgets('chooses theme, colour and language for this device', (
    tester,
  ) async {
    final settings = await pumpPage(tester);

    await tester.tap(find.text('Darstellung'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dunkel'));
    await tester.tap(find.bySemanticsLabel('Ozean'));
    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();

    expect(
      settings.read(),
      const DeviceSettings(
        themeMode: ThemeMode.dark,
        accent: Accent.ocean,
        language: 'en',
      ),
    );
  });

  Future<void> openDeletion(WidgetTester tester) async {
    await tester.tap(find.text('Konto löschen'));
    await tester.pumpAndSettle();
  }

  FilledButton finalButton(WidgetTester tester) => tester.widget<FilledButton>(
    find.widgetWithText(FilledButton, 'Konto endgültig löschen'),
  );

  testWidgets('deletes the account once the word is typed', (tester) async {
    await pumpPage(tester);
    await openDeletion(tester);

    expect(find.textContaining('werden gelöscht: Rom.'), findsOneWidget);
    expect(find.textContaining('bleibt bestehen'), findsOneWidget);
    expect(finalButton(tester).onPressed, isNull);
    await tester.enterText(find.byType(TextField), ' löschen ');
    await tester.pump();
    await tester.tap(find.text('Konto endgültig löschen'));
    await tester.pumpAndSettle();

    expect(
      http.requests.where((request) => request.method == 'DELETE'),
      hasLength(1),
    );
    expect(find.text('Dein Konto ist gelöscht.'), findsOneWidget);
    expect(tokens.session, isNull);
    // The account at the provider stays, so its session ends too.
    expect(authenticator.signOuts, 1);
  });

  testWidgets('names the groups that need another admin', (tester) async {
    deletion = {
      ...deletion,
      'blockingGroups': [
        {'id': groupId, 'name': 'Rom'},
      ],
    };
    await pumpPage(tester);
    await openDeletion(tester);

    expect(find.textContaining('einzige Admin'), findsOneWidget);
    expect(find.text('• Rom'), findsOneWidget);
    expect(find.text('Konto endgültig löschen'), findsNothing);
  });

  testWidgets('keeps the account when the server refuses', (tester) async {
    deleteAnswer = () => jsonResponse({'code': 'unavailable'}, status: 503);
    await pumpPage(tester);
    await openDeletion(tester);

    await tester.enterText(find.byType(TextField), 'LÖSCHEN');
    await tester.pump();
    await tester.tap(find.text('Konto endgültig löschen'));
    await tester.pumpAndSettle();

    expect(find.text('Konto endgültig löschen'), findsOneWidget);
    expect(tokens.session, isNotNull);
    expect(authenticator.signOuts, 0);
  });

  testWidgets('saves payment details, checked before they go', (tester) async {
    me = {
      ...me,
      'paymentDetails': {
        'paypalMe': null,
        'paypalMeLink': null,
        'iban': null,
        'accountHolder': null,
        'wero': null,
      },
    };
    Object? sent;
    patchAnswer = (options) {
      sent = options.data;
      me = {
        ...me,
        'paymentDetails': {
          'paypalMe': 'AliceA1',
          'paypalMeLink': 'https://paypal.me/AliceA1',
          'iban': 'DE89370400440532013000',
          'accountHolder': null,
          'wero': null,
        },
      };
      return jsonResponse(me);
    };
    await pumpPage(tester);
    expect(find.text('Noch nichts hinterlegt'), findsOneWidget);

    await tester.tap(find.text('Zahlungsinfos'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextFormField, 'PayPal.Me-Name'),
      'https://paypal.me/AliceA1/5EUR',
    );
    // Into the next field as a user gets there: by tapping it.
    await tester.tap(find.widgetWithText(TextFormField, 'IBAN'));
    await tester.pump();
    await tester.enterText(
      find.widgetWithText(TextFormField, 'IBAN'),
      'DE88 3704 0044 0532 0130 00',
    );
    await tester.pumpAndSettle();
    expect(find.text('Link einmal prüfen: paypal.me/AliceA1'), findsOneWidget);
    await tester.tap(find.text('Speichern'));
    await tester.pumpAndSettle();
    expect(
      find.text('Diese IBAN stimmt nicht. Prüfe Länge und Ziffern.'),
      findsOne,
    );
    expect(sent, isNull);

    await tester.enterText(
      find.widgetWithText(TextFormField, 'IBAN'),
      'DE89 3704 0044 0532 0130 00',
    );
    await tester.tap(find.text('Speichern'));
    await tester.pumpAndSettle();
    expect(sent, {
      'paymentDetails': {
        'paypalMe': 'https://paypal.me/AliceA1/5EUR',
        'iban': 'DE89 3704 0044 0532 0130 00',
      },
    });
    expect(find.text('Zahlungsinfos gespeichert'), findsOneWidget);
    expect(find.text('PayPal.Me · IBAN'), findsOneWidget);
  });

  testWidgets('offers no payment details on an older server', (tester) async {
    await pumpPage(tester);
    expect(find.text('Zahlungsinfos'), findsNothing);
  });
}
