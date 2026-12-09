import 'dart:async';

import 'package:schplitt/core/push/push_platform.dart';

/// Push without a platform: answers from its fields and records calls.
class FakePushPlatform implements PushPlatform {
  FakePushPlatform({
    this.transport = 'fcm',
    this.unavailable,
    this.permission = PushPermission.granted,
    this.pushToken = const PushToken('token-1'),
    this.opened,
    this.service,
    this.serviceChoice = true,
    this.google = GooglePush.none,
  });

  String? transport;
  PushUnavailable? unavailable;
  PushPermission permission;
  PushToken pushToken;
  String? opened;
  String? service;
  GooglePush google;

  /// What [chooseService] answers; the service it chooses then is
  /// `Distributor`.
  bool serviceChoice;

  /// Holds [token] back until it completes, like a slow distributor.
  Completer<void>? tokenGate;

  PushHandler? handler;
  int permissionRequests = 0;
  int tokensDeleted = 0;
  int settingsOpened = 0;
  int serviceHelpOpened = 0;
  final serviceChoices = <bool>[];
  final vapidKeys = <String?>[];
  final shown = <PushNotification>[];

  @override
  Future<PushStatus> status() async => PushStatus(
    transport: transport,
    unavailable: unavailable,
    permission: permission,
    service: service,
    google: google,
  );

  @override
  Future<PushToken> token({String? vapidKey}) async {
    vapidKeys.add(vapidKey);
    await tokenGate?.future;
    return pushToken;
  }

  @override
  Future<void> deleteToken() async {
    tokensDeleted++;
    if (google != GooglePush.used) return;
    google = GooglePush.offered;
    unavailable = PushUnavailable.distributor;
  }

  @override
  Future<PushPermission> requestPermission() async {
    permissionRequests++;
    return permission;
  }

  @override
  Future<void> openSettings() async => settingsOpened++;

  @override
  Future<bool> chooseService({bool pick = false}) async {
    serviceChoices.add(pick);
    if (serviceChoice) service = 'Distributor';
    return serviceChoice;
  }

  @override
  Future<void> useGoogle() async {
    google = GooglePush.used;
    unavailable = null;
    service = 'Schplitt';
  }

  @override
  Future<void> openServiceHelp() async => serviceHelpOpened++;

  @override
  Future<void> show(PushNotification notification) async =>
      shown.add(notification);

  @override
  Future<String?> listen(PushHandler handler) async {
    this.handler = handler;
    return opened;
  }
}
