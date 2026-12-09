import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:schplitt/core/api/api_client.dart';
import 'package:schplitt/core/auth/auth_controller.dart';
import 'package:schplitt/core/auth/token_store.dart';
import 'package:schplitt/core/push/device_registration.dart';
import 'package:schplitt/core/push/push_platform.dart';
import 'package:schplitt/core/settings/server_url.dart';
import 'package:schplitt/features/notifications/data/notification_settings.dart';
import 'package:schplitt/features/notifications/presentation/notification_settings_card.dart';
import 'package:schplitt_api/schplitt_api.dart';

import '../../helpers/fake_http.dart';
import '../../helpers/fake_push.dart';
import '../../helpers/fakes.dart';
import '../../helpers/pump_app.dart';
import '../../helpers/sync_fixtures.dart';

void main() {
  late FakePushPlatform platform;
  late FakeHttp http;

  setUp(() {
    platform = FakePushPlatform(transport: 'unifiedpush');
    http = FakeHttp(
      (options) => switch (options.path) {
        '/api/v1/push-config' => jsonResponse({
          'transports': ['unifiedpush'],
          'vapidPublicKey': 'B',
        }),
        _ => jsonResponse({'code': 'not_found'}, status: 404),
      },
    );
  });

  Future<void> pumpCard(WidgetTester tester) async {
    final tokens = InMemoryTokenStore(sessionExpiringAt(DateTime.utc(2100)));
    await tester.pumpApp(
      const SingleChildScrollView(child: NotificationSettingsCard()),
      overrides: [
        apiProvider.overrideWithValue(fakeApi(http)),
        serverUrlStoreProvider.overrideWithValue(
          InMemoryServerUrlStore(Uri.parse('https://schplitt.example')),
        ),
        pushPlatformProvider.overrideWithValue(platform),
        pushDeviceStoreProvider.overrideWithValue(InMemoryPushDeviceStore()),
        tokenStoreProvider.overrideWithValue(tokens),
        initialSessionProvider.overrideWithValue(tokens.session),
      ],
    );
    await tester.pumpAndSettle();
  }

  testWidgets('points to apps that deliver UnifiedPush messages', (
    tester,
  ) async {
    platform.unavailable = PushUnavailable.distributor;
    await pumpCard(tester);

    expect(find.textContaining('ntfy'), findsOneWidget);
    await tester.tap(find.text('App finden'));
    await tester.pumpAndSettle();

    expect(platform.serviceHelpOpened, 1);
  });

  testWidgets('offers Google services only if the device has them', (
    tester,
  ) async {
    platform.unavailable = PushUnavailable.distributor;
    await pumpCard(tester);

    expect(find.text('Nutzen'), findsNothing);
  });

  testWidgets('uses Google services after asking, and stops again', (
    tester,
  ) async {
    platform
      ..unavailable = PushUnavailable.distributor
      ..google = GooglePush.offered;
    await pumpCard(tester);

    await tester.tap(find.text('Nutzen'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Nicht jetzt'));
    await tester.pumpAndSettle();
    expect(platform.google, GooglePush.offered);

    await tester.tap(find.text('Nutzen'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Google-Dienste nutzen'));
    await tester.pumpAndSettle();
    expect(platform.google, GooglePush.used);
    expect(platform.vapidKeys, ['B']);
    expect(find.text('Google-Dienste'), findsOneWidget);
    expect(find.text('Ändern'), findsNothing);

    await tester.tap(find.text('Nicht mehr nutzen'));
    await tester.pumpAndSettle();
    expect(platform.google, GooglePush.offered);
    expect(platform.tokensDeleted, 1);
    expect(find.text('Nutzen'), findsOneWidget);
  });

  testWidgets('chooses the app that delivers, then registers', (tester) async {
    platform.apps = ['ntfy', 'Sunup'];
    await pumpCard(tester);

    expect(find.text('Keine Zustell-App gewählt'), findsOneWidget);
    await tester.tap(find.text('Auswählen'));
    await tester.pumpAndSettle();
    expect(find.text('Google-Dienste'), findsNothing);
    await tester.tap(find.text('Sunup'));
    await tester.pumpAndSettle();

    expect(platform.service, 'Sunup');
    expect(find.text('Zugestellt von'), findsOneWidget);
    expect(find.text('Sunup'), findsOneWidget);
    expect(platform.vapidKeys, ['B']);
  });

  testWidgets('offers no change without another way to receive', (
    tester,
  ) async {
    platform
      ..apps = ['ntfy']
      ..service = 'ntfy';
    await pumpCard(tester);

    expect(find.text('ntfy'), findsOneWidget);
    expect(find.text('Ändern'), findsNothing);
  });

  testWidgets('changes nothing if the choice stays the same', (tester) async {
    platform
      ..apps = ['ntfy', 'Sunup']
      ..service = 'ntfy';
    await pumpCard(tester);

    await tester.tap(find.text('Ändern'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithIcon(ListTile, Icons.check));
    await tester.pumpAndSettle();

    expect(platform.service, 'ntfy');
    expect(platform.vapidKeys, isEmpty);
  });

  testWidgets('changes from an app to Google after asking, and back', (
    tester,
  ) async {
    platform
      ..apps = ['ntfy']
      ..service = 'ntfy'
      ..google = GooglePush.offered;
    await pumpCard(tester);

    Future<void> change(String name) async {
      await tester.tap(find.text('Ändern'));
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: find.byType(SimpleDialog),
          matching: find.text(name),
        ),
      );
      await tester.pumpAndSettle();
    }

    await change('Google-Dienste');
    expect(find.textContaining('statt über eine Zustell-App'), findsOneWidget);
    await tester.tap(find.text('Nicht jetzt'));
    await tester.pumpAndSettle();
    expect(platform.google, GooglePush.offered);
    expect(platform.vapidKeys, isEmpty);

    await change('Google-Dienste');
    await tester.tap(find.text('Google-Dienste nutzen'));
    await tester.pumpAndSettle();
    expect(platform.google, GooglePush.used);
    expect(find.text('Google-Dienste'), findsOneWidget);
    expect(platform.vapidKeys, ['B']);

    await change('ntfy');
    expect(platform.google, GooglePush.offered);
    expect(find.text('ntfy'), findsOneWidget);
    expect(platform.vapidKeys, ['B', 'B']);
  });

  testWidgets('shows no such choice with FCM', (tester) async {
    platform.transport = 'fcm';
    await pumpCard(tester);

    expect(find.text('Auswählen'), findsNothing);
    expect(find.text('Ändern'), findsNothing);
  });

  testWidgets('turns all notifications off and on at once', (tester) async {
    platform.transport = 'fcm';
    var saved = DeviceNotificationsResponse(
      (b) => b
        ..newExpenses = true
        ..changedExpenses = false
        ..payments = true
        ..newMembers = true
        ..paymentReminders = true,
    );
    final sent = <Map<String, Object?>>[];
    http = FakeHttp((options) {
      if (options.path == '/api/v1/devices/d1/notifications') {
        final body = Map<String, Object?>.from(options.data as Map);
        sent.add(body);
        saved = saved.rebuild(
          (b) => b
            ..newExpenses = body['newExpenses']! as bool
            ..changedExpenses = body['changedExpenses']! as bool
            ..payments = body['payments']! as bool
            ..newMembers = body['newMembers']! as bool
            ..paymentReminders = body['paymentReminders']! as bool,
        );
        return jsonResponse(null, status: 204);
      }
      return jsonResponse({'code': 'not_found'}, status: 404);
    });
    final store = InMemoryPushDeviceStore()..deviceId = 'd1';
    final tokens = InMemoryTokenStore(sessionExpiringAt(DateTime.utc(2100)));
    await tester.pumpApp(
      const SingleChildScrollView(child: NotificationSettingsCard()),
      overrides: [
        apiProvider.overrideWithValue(fakeApi(http)),
        pushPlatformProvider.overrideWithValue(platform),
        pushDeviceStoreProvider.overrideWithValue(store),
        tokenStoreProvider.overrideWithValue(tokens),
        initialSessionProvider.overrideWithValue(tokens.session),
        serverDeliversProvider.overrideWith((ref, _) async => true),
        deviceNotificationsProvider.overrideWith((ref) async => saved),
      ],
    );
    await tester.pumpAndSettle();

    final all = find.widgetWithText(SwitchListTile, 'Alle Benachrichtigungen');
    expect(tester.widget<SwitchListTile>(all).value, isTrue);
    await tester.tap(all);
    await tester.pumpAndSettle();

    expect(sent.last.values, everyElement(isFalse));
    expect(tester.widget<SwitchListTile>(all).value, isFalse);

    await tester.tap(all);
    await tester.pumpAndSettle();
    expect(sent.last.values, everyElement(isTrue));
  });
}
