import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Whether the app may show notifications.
enum PushPermission {
  granted,

  /// Android still asks the user.
  ask,

  /// Only the system's settings can turn them on.
  blocked,
}

/// Why this device receives no pushes.
enum PushUnavailable {
  /// The build has no push (the `foss` flavor, or no Firebase project).
  build,

  /// Google Play services are missing.
  services,

  /// No UnifiedPush distributor, such as ntfy, is installed (ADR 0008).
  distributor,
}

/// Whether the `foss` flavor receives through the device's Google services,
/// which takes the user's consent (ADR 0008).
enum GooglePush {
  /// The device has no Google services, or the build does not ask.
  none,
  offered,
  used,
}

/// An app on the device that delivers UnifiedPush messages, such as ntfy.
@immutable
class PushService {
  const PushService({
    required this.id,
    required this.name,
    this.chosen = false,
  });

  final String id;
  final String name;
  final bool chosen;
}

/// What the device can do about pushes.
@immutable
class PushStatus {
  const PushStatus({
    required this.transport,
    required this.unavailable,
    required this.permission,
    this.service,
    this.services = const [],
    this.google = GooglePush.none,
  });

  /// A device without push, e.g. in tests.
  static const none = PushStatus(
    transport: null,
    unavailable: PushUnavailable.build,
    permission: PushPermission.blocked,
  );

  /// The transport the server sends to (ADR 0008), such as `fcm`.
  final String? transport;
  final PushUnavailable? unavailable;
  final PushPermission permission;

  /// The app that delivers UnifiedPush messages, such as ntfy, once the
  /// user chose one; always `null` for FCM.
  final String? service;

  /// The apps to choose from, without the Google services ([google]).
  final List<PushService> services;

  final GooglePush google;

  /// Whether the user chooses the app that delivers messages.
  bool get choosesService => transport == 'unifiedpush';

  /// Whether there is another way to receive than the one in use.
  bool get hasOtherService =>
      services.any((service) => !service.chosen) ||
      google == GooglePush.offered;

  bool get available => transport != null && unavailable == null;
}

/// Where the server sends this device's messages (ADR 0008).
@immutable
class PushToken {
  const PushToken(this.value, {this.webPushKeys});

  /// The FCM token, or the UnifiedPush endpoint.
  final String value;

  /// For UnifiedPush only.
  final WebPushKeys? webPushKeys;

  @override
  bool operator ==(Object other) =>
      other is PushToken &&
      other.value == value &&
      other.webPushKeys == webPushKeys;

  @override
  int get hashCode => Object.hash(value, webPushKeys);
}

/// The keys the server encrypts UnifiedPush messages with (RFC 8291), in
/// base64url without padding.
@immutable
class WebPushKeys {
  const WebPushKeys({required this.p256dh, required this.auth});

  final String p256dh;
  final String auth;

  @override
  bool operator ==(Object other) =>
      other is WebPushKeys && other.p256dh == p256dh && other.auth == auth;

  @override
  int get hashCode => Object.hash(p256dh, auth);
}

/// A message from the server (ADR 0008), as the platform received it.
@immutable
class IncomingPush {
  const IncomingPush({
    required this.data,
    required this.visible,
    required this.locale,
    this.deadline,
  });

  /// `type`, `groupId`, and `expenseId` or `paymentId`.
  final Map<String, String> data;

  /// Whether the app is on screen.
  final bool visible;

  /// The device's language, as a BCP 47 tag.
  final String locale;

  /// When the platform stops waiting for the notification, if it says.
  final DateTime? deadline;
}

/// A notification for one entry.
@immutable
class PushNotification {
  const PushNotification({
    required this.tag,
    required this.groupId,
    required this.title,
    required this.body,
    required this.channelName,
    required this.summaryOne,
    required this.summaryOther,
  });

  /// The entry's ID: a later notification for it replaces this one.
  final String tag;
  final String groupId;
  final String title;
  final String body;
  final String channelName;

  /// The text of a group's summary with one notification, and with more,
  /// `%d` standing for how many (ADR 0008); only the platform knows how
  /// many are shown.
  final String summaryOne;
  final String summaryOther;
}

/// What the platform calls in Dart.
abstract interface class PushHandler {
  Future<void> onMessage(IncomingPush push);
  Future<void> onToken(PushToken token);

  /// The transport dropped the registration (ADR 0008).
  void onUnregistered();
  void onOpened(String groupId);
}

/// The app's native push code (ADR 0008).
abstract interface class PushPlatform {
  Future<PushStatus> status();

  /// The transport's token; throws if there is none. UnifiedPush passes
  /// the server's [vapidKey] to the distributor.
  Future<PushToken> token({String? vapidKey});

  /// Makes the transport's token invalid, so nothing sent to it arrives.
  Future<void> deleteToken();

  Future<PushPermission> requestPermission();
  Future<void> openSettings();

  /// Lets the user choose the app that delivers UnifiedPush messages:
  /// the system's default if there is one, else the system's picker.
  /// Returns whether one was chosen.
  Future<bool> chooseService();

  /// Receives UnifiedPush messages through the app with this
  /// [PushService.id] from now on, and no longer through the one before.
  Future<void> useService(String id);

  /// Receives UnifiedPush messages through the device's Google services
  /// from now on, and no longer through an app. Only after the user agreed
  /// (ADR 0008).
  Future<void> useGoogle();

  /// Opens a page that lists apps which deliver UnifiedPush messages.
  Future<void> openServiceHelp();

  Future<void> show(PushNotification notification);

  /// Hands calls from the platform to [handler] and says Dart is ready;
  /// returns the group of a notification tapped before.
  Future<String?> listen(PushHandler handler);
}

/// [PushPlatform] through the channel `de.schepel.schplitt/push`.
class ChannelPushPlatform implements PushPlatform {
  const ChannelPushPlatform();

  static const _channel = MethodChannel('de.schepel.schplitt/push');

  @override
  Future<PushStatus> status() async {
    final Map<Object?, Object?>? status;
    try {
      status = await _channel.invokeMapMethod<Object?, Object?>('status');
    } on MissingPluginException {
      // Platforms without the native code, such as iOS for now.
      return PushStatus.none;
    }
    if (status == null) return PushStatus.none;
    return PushStatus(
      transport: status['transport'] as String?,
      unavailable: PushUnavailable.values.asNameMap()[status['unavailable']],
      permission:
          PushPermission.values.asNameMap()[status['permission']] ??
          PushPermission.blocked,
      service: status['service'] as String?,
      services: [
        for (final service in status['services'] as List<Object?>? ?? const [])
          if (service case {
            'id': final String id,
            'name': final String name,
            'chosen': final bool chosen,
          })
            PushService(id: id, name: name, chosen: chosen),
      ],
      google:
          GooglePush.values.asNameMap()[status['google']] ?? GooglePush.none,
    );
  }

  @override
  Future<PushToken> token({String? vapidKey}) async {
    final token = await _channel.invokeMapMethod<Object?, Object?>('token', {
      'vapidKey': vapidKey,
    });
    return tokenOf(token) ?? (throw StateError('no push token'));
  }

  @override
  Future<void> deleteToken() async {
    try {
      await _channel.invokeMethod<void>('deleteToken');
    } on MissingPluginException {
      // No native push code, no token.
    }
  }

  @override
  Future<PushPermission> requestPermission() async {
    final status = await _channel.invokeMethod<String>('requestPermission');
    return PushPermission.values.asNameMap()[status] ?? PushPermission.blocked;
  }

  @override
  Future<void> openSettings() => _channel.invokeMethod<void>('openSettings');

  @override
  Future<bool> chooseService() async =>
      await _channel.invokeMethod<bool>('chooseService') ?? false;

  @override
  Future<void> useService(String id) =>
      _channel.invokeMethod<void>('useService', {'id': id});

  @override
  Future<void> useGoogle() => _channel.invokeMethod<void>('useGoogle');

  @override
  Future<void> openServiceHelp() =>
      _channel.invokeMethod<void>('openServiceHelp');

  @override
  Future<void> show(PushNotification notification) =>
      _channel.invokeMethod<void>('show', {
        'tag': notification.tag,
        'groupId': notification.groupId,
        'title': notification.title,
        'body': notification.body,
        'channelName': notification.channelName,
        'summaryOne': notification.summaryOne,
        'summaryOther': notification.summaryOther,
      });

  @override
  Future<String?> listen(PushHandler handler) async {
    _channel.setMethodCallHandler((call) async {
      switch (call.method) {
        case 'message':
          final arguments = call.arguments as Map<Object?, Object?>;
          final data = arguments['data'] as Map<Object?, Object?>? ?? {};
          await handler.onMessage(
            IncomingPush(
              data: data.map((key, value) => MapEntry('$key', '$value')),
              visible: arguments['visible'] == true,
              locale: arguments['locale'] as String? ?? 'en',
              deadline: switch (arguments['deadline']) {
                final int millis => DateTime.fromMillisecondsSinceEpoch(millis),
                _ => null,
              },
            ),
          );
        case 'token':
          if (tokenOf(call.arguments) case final token?) {
            await handler.onToken(token);
          }
        case 'unregistered':
          handler.onUnregistered();
        case 'opened':
          if (call.arguments case final String groupId) {
            handler.onOpened(groupId);
          }
      }
    });
    try {
      await _channel.invokeMethod<void>('ready');
      return await _channel.invokeMethod<String>('takeOpened');
    } on MissingPluginException {
      return null;
    }
  }
}

/// The token the platform sends as `token`, with `p256dh` and `auth` for
/// UnifiedPush.
@visibleForTesting
PushToken? tokenOf(Object? arguments) {
  if (arguments is! Map<Object?, Object?>) return null;
  final value = arguments['token'];
  if (value is! String) return null;
  final p256dh = arguments['p256dh'];
  final auth = arguments['auth'];
  return PushToken(
    value,
    webPushKeys: p256dh is String && auth is String
        ? WebPushKeys(p256dh: p256dh, auth: auth)
        : null,
  );
}

final pushPlatformProvider = Provider<PushPlatform>(
  (ref) => const ChannelPushPlatform(),
);
