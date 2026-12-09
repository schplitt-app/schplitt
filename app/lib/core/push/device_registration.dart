import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:schplitt/core/api/api_client.dart';
import 'package:schplitt/core/api/api_failure.dart';
import 'package:schplitt/core/auth/auth_controller.dart';
import 'package:schplitt/core/push/push_platform.dart';
import 'package:schplitt/core/sync/mutation.dart';
import 'package:schplitt_api/schplitt_api.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Keeps this installation's device ID and what the app asked since
/// signing in: for permission, and whether to use Google (ADR 0008).
abstract interface class PushDeviceStore {
  String? get deviceId;
  Future<void> setDeviceId(String? id);

  bool get prompted;
  Future<void> setPrompted({required bool prompted});

  bool get googleAsked;
  Future<void> setGoogleAsked({required bool asked});
}

/// [PushDeviceStore] in shared preferences; none of it is a secret.
class PreferencesPushDeviceStore implements PushDeviceStore {
  PreferencesPushDeviceStore(this._preferences);

  static const deviceIdKey = 'push_device_id';
  static const promptedKey = 'push_prompted';
  static const googleAskedKey = 'push_google_asked';
  static const Set<String> keys = {deviceIdKey, promptedKey, googleAskedKey};

  final SharedPreferencesWithCache _preferences;

  @override
  String? get deviceId => _preferences.getString(deviceIdKey);

  @override
  Future<void> setDeviceId(String? id) => id == null
      ? _preferences.remove(deviceIdKey)
      : _preferences.setString(deviceIdKey, id);

  @override
  bool get prompted => _preferences.getBool(promptedKey) ?? false;

  @override
  Future<void> setPrompted({required bool prompted}) =>
      _preferences.setBool(promptedKey, prompted);

  @override
  bool get googleAsked => _preferences.getBool(googleAskedKey) ?? false;

  @override
  Future<void> setGoogleAsked({required bool asked}) =>
      _preferences.setBool(googleAskedKey, asked);
}

class InMemoryPushDeviceStore implements PushDeviceStore {
  @override
  String? deviceId;

  @override
  bool prompted = false;

  @override
  bool googleAsked = false;

  @override
  Future<void> setDeviceId(String? id) async => deviceId = id;

  @override
  Future<void> setPrompted({required bool prompted}) async =>
      this.prompted = prompted;

  @override
  Future<void> setGoogleAsked({required bool asked}) async =>
      googleAsked = asked;
}

/// Set in `main`; tests keep the one in memory.
final pushDeviceStoreProvider = Provider<PushDeviceStore>(
  (ref) => InMemoryPushDeviceStore(),
);

final deviceRegistrationProvider = Provider<DeviceRegistration>(
  DeviceRegistration.new,
);

/// The ID the server knows this device by, once it registered in this run
/// of the app; `null` before and after signing out.
final registeredDeviceProvider = NotifierProvider<RegisteredDevice, String?>(
  RegisteredDevice.new,
);

class RegisteredDevice extends Notifier<String?> {
  @override
  String? build() => null;

  // A setter would read as a field; this is a state change.
  // ignore: use_setters_to_change_properties
  void set(String? id) => state = id;
}

/// Registers this installation with the server for pushes (ADR 0008).
class DeviceRegistration {
  DeviceRegistration(this._ref);

  /// How long signing out waits for the server to delete the device.
  static const unregisterTimeout = Duration(seconds: 5);

  final Ref _ref;

  /// Registering and deleting, one at a time.
  Future<void> _queue = Future.value();

  /// Counts sign-outs: registrations asked for before one are dropped.
  int _generation = 0;

  /// Whether this run of the app has no push at all.
  bool _unavailable = false;

  /// Completes when the user signs out, so a registration waiting for the
  /// platform's token stops waiting.
  Completer<void> _signedOut = Completer();

  /// Whether the device registered in this run of the app.
  bool get registered => _ref.read(registeredDeviceProvider) != null;

  PushDeviceStore get _store => _ref.read(pushDeviceStoreProvider);
  RegisteredDevice get _registeredDevice =>
      _ref.read(registeredDeviceProvider.notifier);

  /// Registers with the transport's [token], or asks the platform for it.
  /// Does nothing without a session or push; errors leave [registered]
  /// false, so the next sync tries again.
  Future<void> register({PushToken? token}) {
    final generation = _generation;
    // A new token may arrive while the app registers.
    return _queue = _queue.then((_) async {
      if (generation != _generation) return;
      // Asked again after it went through, e.g. by the first sync.
      if (token == null && (registered || _unavailable)) return;
      try {
        await _register(token);
      } on Object catch (error) {
        _registeredDevice.set(null);
        debugPrint('Registering for pushes failed: ${apiFailureOf(error)}');
      }
    });
  }

  Future<void> _register(PushToken? token) async {
    if (_ref.read(authControllerProvider) == null) return;
    final platform = _ref.read(pushPlatformProvider);
    final status = await platform.status();
    final transport = switch (status.transport) {
      'fcm' => TransportDto.fcm,
      'unifiedpush' => TransportDto.unifiedpush,
      _ => null,
    };
    if (!status.available || transport == null) {
      // A distributor may be installed while the app runs (ADR 0008).
      _unavailable = status.unavailable != PushUnavailable.distributor;
      return;
    }
    final devices = _ref.read(apiProvider).getDevicesApi();
    final signedOut = _signedOut.future;
    final pushToken =
        token ??
        await Future.any<PushToken>([
          platform.token(
            // The distributor ties the endpoint to the server's key
            // (ADR 0008).
            vapidKey: transport == TransportDto.unifiedpush
                ? (await devices.getPushConfig()).requireData.vapidPublicKey
                : null,
          ),
          // A distributor may take long to answer; signing out need not
          // wait for it.
          signedOut.then<PushToken>((_) => throw StateError('signed out')),
        ]);
    final keys = pushToken.webPushKeys;
    // Another user's ID (409 id_taken) gets a new one, once.
    for (var attempt = 0; ; attempt++) {
      var id = _store.deviceId;
      if (id == null) {
        id = newId();
        await _store.setDeviceId(id);
      }
      try {
        await devices.registerDevice(
          deviceId: id,
          registerDeviceRequest: RegisterDeviceRequest(
            (b) => b
              ..transport = transport
              ..token = pushToken.value
              ..webPushKeys = keys == null
                  ? null
                  : (WebPushKeysRequestBuilder()
                      ..p256dh = keys.p256dh
                      ..auth = keys.auth),
          ),
        );
        _registeredDevice.set(id);
        return;
      } on Object catch (error) {
        if (attempt > 0 || problemCodeOf(error) != 'id_taken') rethrow;
        await _store.setDeviceId(null);
      }
    }
  }

  /// Registers again with a token the platform fetches anew, e.g. after
  /// the user chose another app that delivers UnifiedPush messages.
  Future<void> registerAgain() {
    _unavailable = false;
    _registeredDevice.set(null);
    return register();
  }

  /// The transport dropped the registration: the next sync registers
  /// again.
  void lost() => _registeredDevice.set(null);

  void _cancelWaiting() {
    _signedOut.complete();
    _signedOut = Completer();
  }

  /// Asks, once per sign-in, for permission to notify if Android still
  /// asks, and lets the user choose the app that delivers UnifiedPush
  /// messages if none is chosen yet (ADR 0008). Only if the device can
  /// receive pushes at all, and only while the app is on screen, which
  /// the caller makes sure of.
  ///
  /// Without such an app, [askGoogle] asks once whether to use the device's
  /// Google services instead; after a no, the account page still offers it.
  Future<void> askPermissionOnce({
    required Future<bool> Function() askGoogle,
  }) async {
    if (_store.prompted || _ref.read(authControllerProvider) == null) return;
    final platform = _ref.read(pushPlatformProvider);
    var status = await platform.status();
    if (status.unavailable == PushUnavailable.distributor &&
        status.google == GooglePush.offered &&
        !_store.googleAsked) {
      await _store.setGoogleAsked(asked: true);
      if (!await askGoogle()) return;
      // Signed out while the question was open.
      if (_ref.read(authControllerProvider) == null) return;
      await useGoogle();
      status = await platform.status();
    }
    if (!status.available) return;
    await _store.setPrompted(prompted: true);
    if (status.choosesService && status.service == null) {
      // Registering waits for the distributor; the permission need not.
      if (await platform.chooseService()) unawaited(registerAgain());
    }
    if (status.permission == PushPermission.ask) {
      await platform.requestPermission();
    }
  }

  /// Receives through the app with this [PushService.id], no longer through
  /// the one before or Google. The server keeps the device and its settings.
  Future<void> useService(String id) async {
    await _ref.read(pushPlatformProvider).useService(id);
    unawaited(registerAgain());
  }

  /// Receives through the device's Google services: the user agreed
  /// (ADR 0008). Registering goes on by itself.
  Future<void> useGoogle() async {
    await _store.setGoogleAsked(asked: true);
    await _ref.read(pushPlatformProvider).useGoogle();
    unawaited(registerAgain());
  }

  /// Takes that back: Google's token becomes invalid, the server forgets
  /// the device, and the app does not ask again. Registers anew if an app
  /// that delivers messages is installed by now.
  Future<void> stopGoogle() async {
    await unregister();
    final prompted = _store.prompted;
    await forget();
    await _store.setPrompted(prompted: prompted);
    await _store.setGoogleAsked(asked: true);
    unawaited(registerAgain());
  }

  /// Deletes the device on the server, as far as it answers in time.
  /// Before signing out, while the session is still there; registrations
  /// asked for until now are dropped. [forget] follows.
  Future<void> unregister() {
    _generation++;
    _cancelWaiting();
    return _queue = _queue.then((_) async {
      final id = _store.deviceId;
      if (id == null) return;
      try {
        await _ref
            .read(apiProvider)
            .getDevicesApi()
            .deleteDevice(deviceId: id)
            .timeout(unregisterTimeout);
      } on Object catch (error) {
        // The token goes in forget, so the server drops the device the
        // next time it sends.
        debugPrint('Deleting the device failed: ${apiFailureOf(error)}');
      }
    });
  }

  /// Forgets the device and its token without asking the server, so
  /// pushes for this user stop reaching the phone: the next sign-in
  /// chooses a new ID and a new token, and asks for permission again.
  Future<void> forget() async {
    _generation++;
    _cancelWaiting();
    _unavailable = false;
    _registeredDevice.set(null);
    await _store.setDeviceId(null);
    await _store.setPrompted(prompted: false);
    await _store.setGoogleAsked(asked: false);
    try {
      await _ref.read(pushPlatformProvider).deleteToken();
    } on Object catch (error) {
      debugPrint('Deleting the push token failed: $error');
    }
  }
}
