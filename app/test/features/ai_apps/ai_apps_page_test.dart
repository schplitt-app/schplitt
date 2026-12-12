import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:schplitt/core/api/api_client.dart';
import 'package:schplitt/core/db/app_database.dart';
import 'package:schplitt/core/sync/sync_store.dart';
import 'package:schplitt/features/ai_apps/presentation/ai_apps_page.dart';

import '../../helpers/fake_http.dart';
import '../../helpers/pump_app.dart';
import '../../helpers/sync_fixtures.dart';

void main() {
  late AppDatabase db;
  late FakeHttp http;
  late Map<String, Object?> settings;

  const app = {
    'id': '0193a6e0-0000-7000-8000-00000000a001',
    'name': 'Claude',
    'origin': 'claude.ai',
    'status': 'pending',
    'createdAt': '2026-12-12T10:00:00Z',
  };
  const key = {
    'id': '0193a6e0-0000-7000-8000-00000000b001',
    'name': 'Ollama',
    'createdAt': '2026-12-12T10:00:00Z',
    'expiresAt': '2027-01-11T10:00:00Z',
  };

  setUp(() {
    db = memoryDatabase();
    settings = {
      'access': 'add',
      'apps': [app],
      'keys': <Object>[],
      'maxClients': 3,
    };
    http = FakeHttp((options) {
      final path = options.path;
      if (path == '/api/v1/me/ai' && options.method == 'GET') {
        return jsonResponse(settings);
      }
      if (path == '/api/v1/me/ai' && options.method == 'PATCH') {
        settings = {...settings, ...(options.data as Map<String, Object?>)};
        return jsonResponse(settings);
      }
      if (path.endsWith('/approve')) {
        final approved = {...app, 'status': 'approved'};
        settings = {
          ...settings,
          'apps': [approved],
        };
        return jsonResponse(approved);
      }
      if (path == '/api/v1/me/ai/keys') {
        settings = {
          ...settings,
          'keys': [key],
        };
        return jsonResponse({
          'key': key,
          'token': 'schplitt_agent_secret',
        }, status: 201);
      }
      return jsonResponse(null, status: 404);
    });
  });
  tearDown(() => db.close());

  Future<void> pump(WidgetTester tester) => tester.pumpApp(
    const AiAppsPage(),
    // Tall enough to build the whole list.
    size: const Size(400, 2400),
    overrides: [
      databaseProvider.overrideWithValue(db),
      apiProvider.overrideWithValue(fakeApi(http)),
    ],
  );

  testWidgets('lets the user allow an app that signed in', (tester) async {
    await pump(tester);
    await tester.pumpAndSettle();
    expect(find.text('Wartet auf dich'), findsOneWidget);
    expect(find.text('Gehört zu claude.ai'), findsOneWidget);
    expect(find.textContaining('0 von 3'), findsOneWidget);
    // The own level is kept for the app actions.
    expect(await SyncStore(db).agentAccess(), 'add');

    await tester.tap(find.text('Zulassen'));
    await tester.pumpAndSettle();
    expect(
      http.requests.map((r) => r.path),
      contains('/api/v1/me/ai/apps/${app['id']}/approve'),
    );
    expect(find.text('Wartet auf dich'), findsNothing);
    expect(find.text('Claude (claude.ai)'), findsOneWidget);
    expect(find.text('Zugelassen'), findsOneWidget);
    expect(find.textContaining('1 von 3'), findsOneWidget);
  });

  testWidgets('creates a key and shows it once', (tester) async {
    await pump(tester);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Schlüssel erstellen'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'Ollama');
    await tester.tap(find.text('Schlüssel erstellen').last);
    await tester.pumpAndSettle();

    final sent = http.requests.firstWhere(
      (request) => request.path == '/api/v1/me/ai/keys',
    );
    expect(sent.path, '/api/v1/me/ai/keys');
    expect(sent.data, {'name': 'Ollama', 'days': 90});
    expect(find.text('schplitt_agent_secret'), findsOneWidget);
    expect(find.text('Schlüssel „Ollama“'), findsOneWidget);
  });

  testWidgets('says so when the server cannot be reached', (tester) async {
    http = FakeHttp(
      (options) => throw DioException.connectionError(
        requestOptions: options,
        reason: 'offline',
      ),
    );
    await pump(tester);
    await tester.pumpAndSettle();
    expect(find.text('Erneut versuchen'), findsOneWidget);
  });
}
