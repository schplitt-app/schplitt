import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:schplitt/core/auth/auth_config_client.dart';
import 'package:schplitt/core/router.dart';
import 'package:schplitt/core/settings/server_url.dart';
import 'package:schplitt/features/server_setup/presentation/server_setup_page.dart';

import '../../helpers/fake_http.dart';
import '../../helpers/fakes.dart';
import '../../helpers/pump_app.dart';

void main() {
  late InMemoryServerUrlStore store;
  late FakeHttp http;

  Future<void> pumpPage(
    WidgetTester tester,
    ResponseBody Function(RequestOptions) server,
  ) async {
    store = InMemoryServerUrlStore();
    http = FakeHttp(server);
    final router = GoRouter(
      initialLocation: Routes.setup,
      routes: [
        GoRoute(path: Routes.setup, builder: (_, _) => const ServerSetupPage()),
        GoRoute(path: Routes.signIn, builder: (_, _) => const Text('sign-in')),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpRouterApp(
      router,
      overrides: [
        serverUrlStoreProvider.overrideWithValue(store),
        authConfigClientProvider.overrideWithValue(AuthConfigClient(http)),
      ],
    );
  }

  Future<void> submit(WidgetTester tester, String address) async {
    await tester.enterText(find.byType(TextField), address);
    await tester.tap(find.text('Weiter'));
    await tester.pumpAndSettle();
  }

  testWidgets('keeps the address once a Schplitt server answers', (
    tester,
  ) async {
    await pumpPage(
      tester,
      (_) => jsonResponse({
        'issuer': 'https://auth.example.org/realms/schplitt',
        'clientId': 'schplitt-app',
        'scopes': ['openid'],
        'resourceIndicator': false,
      }),
    );

    await submit(tester, 'schplitt.example.org/');

    expect(
      http.requests.single.uri,
      Uri.parse('https://schplitt.example.org/api/v1/auth-config'),
    );
    expect(store.url, Uri.parse('https://schplitt.example.org'));
    expect(find.text('sign-in'), findsOneWidget);
  });

  testWidgets('a server in trouble is not called a wrong address', (
    tester,
  ) async {
    await pumpPage(tester, (_) => jsonResponse({'status': 503}, status: 503));

    await submit(tester, 'schplitt.example.org');

    expect(find.textContaining('Fehler auf dem Server'), findsOneWidget);
    expect(store.url, isNull);
  });

  testWidgets('says so when another server answers', (tester) async {
    await pumpPage(tester, (_) => jsonResponse('<html>', status: 404));

    await submit(tester, 'example.org');

    expect(
      find.text('Unter dieser Adresse läuft kein Schplitt-Server.'),
      findsOneWidget,
    );
    expect(store.url, isNull);
  });

  testWidgets('refuses an invalid address without asking', (tester) async {
    await pumpPage(tester, (_) => jsonResponse({}));

    await submit(tester, 'ftp://example.org');

    expect(find.text('Das ist keine gültige Adresse.'), findsOneWidget);
    expect(http.requests, isEmpty);
  });
}
