import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:schplitt/core/api/api_client.dart';
import 'package:schplitt/core/auth/auth_controller.dart';
import 'package:schplitt/core/auth/token_store.dart';
import 'package:schplitt/core/push/device_registration.dart';
import 'package:schplitt/core/push/push_platform.dart';
import 'package:schplitt/core/settings/server_url.dart';

import '../../helpers/fake_http.dart';
import '../../helpers/fake_push.dart';
import '../../helpers/fakes.dart';
import '../../helpers/sync_fixtures.dart';

void main() {
  late FakePushPlatform platform;
  late InMemoryPushDeviceStore store;
  late FakeHttp http;
  late ResponseBody Function(RequestOptions) answer;

  ProviderContainer containerFor({bool signedIn = true}) {
    final container = ProviderContainer(
      overrides: [
        serverUrlStoreProvider.overrideWithValue(
          InMemoryServerUrlStore(Uri.parse('https://schplitt.example')),
        ),
        tokenStoreProvider.overrideWithValue(InMemoryTokenStore()),
        initialSessionProvider.overrideWithValue(
          signedIn ? sessionExpiringAt(DateTime.utc(2100)) : null,
        ),
        apiProvider.overrideWithValue(fakeApi(http)),
        pushPlatformProvider.overrideWithValue(platform),
        pushDeviceStoreProvider.overrideWithValue(store),
      ],
    );
    addTearDown(container.dispose);
    return container;
  }

  Map<String, Object?> bodyOf(RequestOptions options) =>
      (options.data is String
              ? jsonDecode(options.data as String)
              : options.data)
          as Map<String, Object?>;

  ResponseBody device(RequestOptions options) => jsonResponse({
    'id': options.path.split('/').last,
    'transport': 'fcm',
    'notifications': {
      'newExpenses': true,
      'changedExpenses': true,
      'payments': true,
      'newMembers': true,
      'paymentReminders': true,
    },
  });

  setUp(() {
    platform = FakePushPlatform();
    store = InMemoryPushDeviceStore();
    answer = device;
    http = FakeHttp((options) => answer(options));
  });

  group('register', () {
    test('sends the token under a new ID, once per run', () async {
      final container = containerFor();
      final registration = container.read(deviceRegistrationProvider);

      await registration.register();
      await registration.register();

      expect(http.requests, hasLength(1));
      final request = http.requests.single;
      expect(request.method, 'PUT');
      expect(request.path, '/api/v1/devices/${store.deviceId}');
      expect(bodyOf(request), {'transport': 'fcm', 'token': 'token-1'});
      expect(store.deviceId, matches(RegExp('^[0-9a-f-]{14}7')));
      expect(registration.registered, isTrue);
      expect(container.read(registeredDeviceProvider), store.deviceId);
    });

    test('registers a UnifiedPush endpoint with its keys', () async {
      const vapidKey = 'BVapidKey';
      platform
        ..transport = 'unifiedpush'
        ..pushToken = const PushToken(
          'https://ntfy.example/up123',
          webPushKeys: WebPushKeys(p256dh: 'BKey', auth: 'secret'),
        );
      answer = (options) => options.path == '/api/v1/push-config'
          ? jsonResponse({
              'transports': ['unifiedpush'],
              'vapidPublicKey': vapidKey,
            })
          : device(options);
      final registration = containerFor().read(deviceRegistrationProvider);

      await registration.register();

      expect(platform.vapidKeys, [vapidKey]);
      expect(bodyOf(http.requests.last), {
        'transport': 'unifiedpush',
        'token': 'https://ntfy.example/up123',
        'webPushKeys': {'p256dh': 'BKey', 'auth': 'secret'},
      });
      expect(registration.registered, isTrue);
    });

    test('registers again with a new token after registering', () async {
      final registration = containerFor().read(deviceRegistrationProvider);
      await registration.register();
      platform.pushToken = const PushToken('token-2');

      await registration.registerAgain();

      expect(http.requests, hasLength(2));
      expect(bodyOf(http.requests.last)['token'], 'token-2');
    });

    test('registers once a distributor is installed', () async {
      platform
        ..transport = 'unifiedpush'
        ..unavailable = PushUnavailable.distributor;
      answer = (options) => options.path == '/api/v1/push-config'
          ? jsonResponse({'transports': <String>[], 'vapidPublicKey': 'B'})
          : device(options);
      final registration = containerFor().read(deviceRegistrationProvider);
      await registration.register();
      platform.unavailable = null;

      await registration.register();

      expect(registration.registered, isTrue);
    });

    test('registers again after the transport dropped it', () async {
      final registration = containerFor().read(deviceRegistrationProvider);
      await registration.register();

      registration.lost();
      expect(registration.registered, isFalse);
      await registration.register();

      expect(http.requests, hasLength(2));
      expect(registration.registered, isTrue);
    });

    test('signing out does not wait for a slow distributor', () async {
      platform.tokenGate = Completer();
      final registration = containerFor().read(deviceRegistrationProvider);
      final registering = registration.register();

      await registration.unregister().timeout(const Duration(seconds: 1));
      await registering;

      expect(http.requests, isEmpty);
      expect(registration.registered, isFalse);
    });

    test('sends a new token under the same ID', () async {
      final registration = containerFor().read(deviceRegistrationProvider);
      await registration.register();
      final id = store.deviceId;

      await registration.register(token: const PushToken('token-2'));

      expect(http.requests, hasLength(2));
      expect(http.requests.last.path, '/api/v1/devices/$id');
      expect(bodyOf(http.requests.last)['token'], 'token-2');
    });

    test('asks a device without push only once per run', () async {
      platform.transport = null;
      final registration = containerFor().read(deviceRegistrationProvider);
      await registration.register();
      platform.transport = 'fcm';

      await registration.register();

      expect(http.requests, isEmpty);
    });

    test('does nothing without push or signed out', () async {
      platform.unavailable = PushUnavailable.services;
      await containerFor().read(deviceRegistrationProvider).register();
      platform
        ..unavailable = null
        ..transport = null;
      await containerFor().read(deviceRegistrationProvider).register();
      platform.transport = 'fcm';
      await containerFor(signedIn: false)
          .read(deviceRegistrationProvider)
          .register();

      expect(http.requests, isEmpty);
      expect(store.deviceId, isNull);
    });

    test("takes a new ID once another user's is taken", () async {
      store.deviceId = uuid(7);
      answer = (options) => options.path.endsWith(uuid(7))
          ? jsonResponse({'code': 'id_taken'}, status: 409)
          : device(options);
      final registration = containerFor().read(deviceRegistrationProvider);

      await registration.register();

      expect(http.requests, hasLength(2));
      expect(store.deviceId, isNot(uuid(7)));
      expect(http.requests.last.path, '/api/v1/devices/${store.deviceId}');
      expect(registration.registered, isTrue);
    });

    test('tries again after a failure', () async {
      answer = (_) => jsonResponse({'code': 'internal'}, status: 500);
      final registration = containerFor().read(deviceRegistrationProvider);

      await registration.register();
      expect(registration.registered, isFalse);

      answer = device;
      await registration.register();
      expect(registration.registered, isTrue);
      expect(http.requests, hasLength(2));
      expect(http.requests.first.path, http.requests.last.path);
    });
  });

  group('unregister', () {
    test('deletes the device on the server', () async {
      final registration = containerFor().read(deviceRegistrationProvider);
      await registration.register();
      final id = store.deviceId;
      answer = (_) => ResponseBody.fromString('', 204);

      await registration.unregister();

      expect(http.requests.last.method, 'DELETE');
      expect(http.requests.last.path, '/api/v1/devices/$id');
    });

    test('drops a registration asked for before it', () async {
      final registration = containerFor().read(deviceRegistrationProvider);
      await registration.register();
      answer = (_) => ResponseBody.fromString('', 204);

      final again = registration.register(token: const PushToken('token-2'));
      final gone = registration.unregister();
      await Future.wait([again, gone]);

      expect(http.requests.map((request) => request.method), ['PUT', 'DELETE']);
    });

    test('goes on when the server is unreachable', () async {
      store.deviceId = uuid(7);
      answer = (options) => throw DioException.connectionError(
        requestOptions: options,
        reason: 'offline',
      );

      await containerFor().read(deviceRegistrationProvider).unregister();

      expect(http.requests.single.method, 'DELETE');
    });

    test('asks nothing of the server without a device', () async {
      await containerFor().read(deviceRegistrationProvider).unregister();

      expect(http.requests, isEmpty);
    });
  });

  group('forget', () {
    test('forgets the device and its token', () async {
      final container = containerFor();
      final registration = container.read(deviceRegistrationProvider);
      await registration.register();
      store.prompted = true;

      await registration.forget();

      expect(store.deviceId, isNull);
      expect(store.prompted, isFalse);
      expect(registration.registered, isFalse);
      expect(container.read(registeredDeviceProvider), isNull);
      expect(platform.tokensDeleted, 1);
    });

    test('signing out deletes the device first', () async {
      final container = containerFor();
      await container.read(deviceRegistrationProvider).register();
      answer = (_) => ResponseBody.fromString('', 204);

      await container.read(deviceRegistrationProvider).unregister();
      await container.read(authControllerProvider.notifier).forget();

      expect(http.requests.last.method, 'DELETE');
      expect(store.deviceId, isNull);
      expect(platform.tokensDeleted, 1);
    });
  });

  group('askPermissionOnce', () {
    late int googleQuestions;
    late bool googleAnswer;

    setUp(() {
      googleQuestions = 0;
      googleAnswer = false;
    });

    Future<bool> askGoogle() async {
      googleQuestions++;
      return googleAnswer;
    }

    test('asks once while Android asks', () async {
      platform.permission = PushPermission.ask;
      final registration = containerFor().read(deviceRegistrationProvider);

      await registration.askPermissionOnce(askGoogle: askGoogle);
      await registration.askPermissionOnce(askGoogle: askGoogle);

      expect(platform.permissionRequests, 1);
      expect(store.prompted, isTrue);
    });

    test('does not ask once notifications are allowed or blocked', () async {
      for (final permission in [
        PushPermission.granted,
        PushPermission.blocked,
      ]) {
        platform.permission = permission;
        store.prompted = false;
        await containerFor()
            .read(deviceRegistrationProvider)
            .askPermissionOnce(askGoogle: askGoogle);
      }

      expect(platform.permissionRequests, 0);
    });

    test(
      'lets the user choose a UnifiedPush app once, then registers',
      () async {
        platform
          ..transport = 'unifiedpush'
          ..permission = PushPermission.ask;
        answer = (options) => options.path == '/api/v1/push-config'
            ? jsonResponse({'transports': <String>[], 'vapidPublicKey': 'B'})
            : device(options);
        final container = containerFor();
        final registration = container.read(deviceRegistrationProvider);

        await registration.askPermissionOnce(askGoogle: askGoogle);
        await registration.askPermissionOnce(askGoogle: askGoogle);
        await registration.register();

        expect(platform.serviceChoices, 1);
        expect(platform.permissionRequests, 1);
        expect(registration.registered, isTrue);
      },
    );

    test('does not choose a UnifiedPush app when one is chosen', () async {
      platform
        ..transport = 'unifiedpush'
        ..service = 'ntfy';

      await containerFor()
          .read(deviceRegistrationProvider)
          .askPermissionOnce(askGoogle: askGoogle);

      expect(platform.serviceChoices, 0);
    });

    test('switching between an app and Google keeps the device', () async {
      platform
        ..transport = 'unifiedpush'
        ..apps = ['ntfy']
        ..service = 'ntfy'
        ..google = GooglePush.offered;
      answer = (options) => options.path == '/api/v1/push-config'
          ? jsonResponse({'transports': <String>[], 'vapidPublicKey': 'B'})
          : device(options);
      final registration = containerFor().read(deviceRegistrationProvider);
      await registration.register();
      final id = store.deviceId;

      platform.pushToken = const PushToken('google');
      await registration.useGoogle();
      await registration.register();
      expect((http.requests.last.data as Map)['token'], 'google');

      platform.pushToken = const PushToken('ntfy');
      await registration.useService('ntfy');
      await registration.register();
      expect((http.requests.last.data as Map)['token'], 'ntfy');

      expect(platform.google, GooglePush.offered);
      expect(store.deviceId, id);
      expect(http.requests.map((r) => r.method), isNot(contains('DELETE')));
    });

    group('without an app that delivers messages', () {
      setUp(() {
        platform
          ..transport = 'unifiedpush'
          ..unavailable = PushUnavailable.distributor
          ..google = GooglePush.offered
          ..permission = PushPermission.ask;
        answer = (options) => options.path == '/api/v1/push-config'
            ? jsonResponse({'transports': <String>[], 'vapidPublicKey': 'B'})
            : device(options);
      });

      test('uses Google once the user agrees, then registers', () async {
        googleAnswer = true;
        final registration = containerFor().read(deviceRegistrationProvider);

        await registration.askPermissionOnce(askGoogle: askGoogle);
        await registration.register();

        expect(googleQuestions, 1);
        expect(platform.google, GooglePush.used);
        expect(platform.vapidKeys, ['B']);
        expect(platform.serviceChoices, 0);
        expect(platform.permissionRequests, 1);
        expect(registration.registered, isTrue);
      });

      test('leaves Google alone after a no and asks only once', () async {
        final registration = containerFor().read(deviceRegistrationProvider);

        await registration.askPermissionOnce(askGoogle: askGoogle);
        await registration.askPermissionOnce(askGoogle: askGoogle);
        await registration.register();

        expect(googleQuestions, 1);
        expect(platform.google, GooglePush.offered);
        expect(platform.vapidKeys, isEmpty);
        expect(registration.registered, isFalse);
        // An app installed later still gets its questions.
        expect(store.prompted, isFalse);
      });

      test('does not ask on a device without Google services', () async {
        platform.google = GooglePush.none;

        await containerFor()
            .read(deviceRegistrationProvider)
            .askPermissionOnce(askGoogle: askGoogle);

        expect(googleQuestions, 0);
      });

      test('stopping deletes the token and the device', () async {
        final registration = containerFor().read(deviceRegistrationProvider);
        await registration.useGoogle();
        await registration.register();
        expect(registration.registered, isTrue);

        await registration.stopGoogle();
        await registration.register();

        expect(http.requests.last.method, 'DELETE');
        expect(platform.tokensDeleted, 1);
        expect(platform.google, GooglePush.offered);
        expect(store.deviceId, isNull);
        expect(registration.registered, isFalse);
        expect(store.googleAsked, isTrue);
      });

      test('the next sign-in may ask again', () async {
        store.googleAsked = true;

        await containerFor().read(deviceRegistrationProvider).forget();

        expect(store.googleAsked, isFalse);
      });
    });

    test('waits for a device that can receive pushes', () async {
      platform
        ..permission = PushPermission.ask
        ..unavailable = PushUnavailable.services;
      final registration = containerFor().read(deviceRegistrationProvider);

      await registration.askPermissionOnce(askGoogle: askGoogle);

      expect(platform.permissionRequests, 0);
      expect(store.prompted, isFalse);
    });
  });
}
