import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:schplitt/core/api/api_client.dart';
import 'package:schplitt/core/api/api_failure.dart';
import 'package:schplitt/core/push/device_registration.dart';
import 'package:schplitt/core/push/push_platform.dart';
import 'package:schplitt_api/schplitt_api.dart';

/// What this device can do about pushes.
final FutureProvider<PushStatus> pushStatusProvider =
    FutureProvider.autoDispose(
      (ref) => ref.watch(pushPlatformProvider).status(),
    );

/// Whether the server delivers to the transport, such as `fcm`
/// (ADR 0008).
final FutureProviderFamily<bool, String> serverDeliversProvider = FutureProvider
    .autoDispose
    .family((ref, transport) async {
      final response = await ref
          .watch(apiProvider)
          .getDevicesApi()
          .getPushConfig();
      return response.requireData.transports.any(
        (delivered) => delivered.name == transport,
      );
    });

/// This device's settings on the server, or `null` until it registered in
/// this run of the app.
final FutureProvider<DeviceNotificationsResponse?> deviceNotificationsProvider =
    FutureProvider.autoDispose((ref) async {
      final id = ref.watch(registeredDeviceProvider);
      if (id == null) return null;
      try {
        final response = await ref
            .watch(apiProvider)
            .getDevicesApi()
            .getDevice(deviceId: id);
        return response.requireData.notifications;
      } on Object catch (error) {
        if (apiFailureOf(error) == ApiFailure.notFound) return null;
        rethrow;
      }
    });

/// Whether the user muted the group (ADR 0008).
final FutureProviderFamily<bool, String> groupMutedProvider = FutureProvider
    .autoDispose
    .family((ref, groupId) async {
      final response = await ref
          .watch(apiProvider)
          .getDevicesApi()
          .getGroupNotifications(groupId: groupId);
      return response.requireData.muted;
    });

final notificationSettingsProvider = Provider<NotificationSettings>(
  NotificationSettings.new,
);

/// Changes notification settings on the server; needs a connection.
class NotificationSettings {
  NotificationSettings(this._ref);

  final Ref _ref;

  DevicesApi get _devices => _ref.read(apiProvider).getDevicesApi();

  Future<void> updateDevice(DeviceNotificationsResponse settings) async {
    final id = _ref.read(pushDeviceStoreProvider).deviceId;
    if (id == null) return;
    await _devices.updateDeviceNotifications(
      deviceId: id,
      updateDeviceNotificationsRequest: UpdateDeviceNotificationsRequest(
        (b) => b
          ..newExpenses = settings.newExpenses
          ..changedExpenses = settings.changedExpenses
          ..payments = settings.payments
          ..newMembers = settings.newMembers
          ..paymentReminders = settings.paymentReminders,
      ),
    );
    _ref.invalidate(deviceNotificationsProvider);
  }

  Future<void> setMuted(String groupId, {required bool muted}) async {
    await _devices.updateGroupNotifications(
      groupId: groupId,
      updateGroupNotificationsRequest: UpdateGroupNotificationsRequest(
        (b) => b..muted = muted,
      ),
    );
    _ref.invalidate(groupMutedProvider(groupId));
  }
}
