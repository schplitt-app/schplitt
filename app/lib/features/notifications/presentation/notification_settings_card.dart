import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:schplitt/core/api/api_failure.dart';
import 'package:schplitt/core/push/device_registration.dart';
import 'package:schplitt/core/push/push_platform.dart';
import 'package:schplitt/features/members/presentation/members_tab.dart';
import 'package:schplitt/features/notifications/data/notification_settings.dart';
import 'package:schplitt/features/notifications/presentation/google_push_dialog.dart';
import 'package:schplitt/features/notifications/presentation/push_service_dialog.dart';
import 'package:schplitt/l10n/app_localizations.dart';
import 'package:schplitt_api/schplitt_api.dart';

/// This device's notification settings (ADR 0008), and why notifications
/// cannot arrive if they cannot.
class NotificationSettingsCard extends ConsumerStatefulWidget {
  const NotificationSettingsCard({super.key});

  @override
  ConsumerState<NotificationSettingsCard> createState() =>
      _NotificationSettingsCardState();
}

class _NotificationSettingsCardState
    extends ConsumerState<NotificationSettingsCard> {
  late final AppLifecycleListener _lifecycle;

  /// The settings while a change is on its way.
  DeviceNotificationsResponse? _pending;

  @override
  void initState() {
    super.initState();
    // Back from the system's settings, the permission may have changed.
    _lifecycle = AppLifecycleListener(
      onResume: () => ref.invalidate(pushStatusProvider),
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  Future<void> _change(
    DeviceNotificationsResponse current,
    void Function(DeviceNotificationsResponseBuilder) change,
  ) async {
    final next = current.rebuild(change);
    setState(() => _pending = next);
    await runOnline(
      context,
      () => ref.read(notificationSettingsProvider).updateDevice(next),
    );
    if (mounted) setState(() => _pending = null);
  }

  Future<void> _allow(PushPermission permission) async {
    final platform = ref.read(pushPlatformProvider);
    if (permission == PushPermission.ask) {
      await platform.requestPermission();
    } else {
      await platform.openSettings();
    }
    ref.invalidate(pushStatusProvider);
  }

  /// Lets the user choose what delivers UnifiedPush messages, an app or the
  /// Google services, and registers anew with it (ADR 0008).
  Future<void> _chooseService(PushStatus status) async {
    final registration = ref.read(deviceRegistrationProvider);
    final choice = await choosePushService(context, status);
    if (choice == null || !mounted) return;
    if (choice.app case final app?) {
      if (app.chosen) return;
      await registration.useService(app.id);
      if (mounted) ref.invalidate(pushStatusProvider);
    } else if (status.google != GooglePush.used) {
      await _useGoogle(hasApp: true);
    }
  }

  /// Asks before the Google services get to know this device (ADR 0008).
  Future<void> _useGoogle({bool hasApp = false}) async {
    final registration = ref.read(deviceRegistrationProvider);
    if (!await askGooglePush(context, hasApp: hasApp)) return;
    await registration.useGoogle();
    if (mounted) ref.invalidate(pushStatusProvider);
  }

  Future<void> _stopGoogle() async {
    await ref.read(deviceRegistrationProvider).stopGoogle();
    if (mounted) ref.invalidate(pushStatusProvider);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodyMedium?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final statusValue = ref.watch(pushStatusProvider);
    final status = statusValue.value;

    Widget note(String text, {Widget? action}) => ListTile(
      leading: const Icon(Icons.info_outline),
      title: Text(text, style: muted),
      trailing: action,
    );

    final List<Widget> children;
    if (statusValue case AsyncValue(:final error?, hasValue: false)) {
      children = [
        note(
          apiFailureMessage(l10n, error),
          action: IconButton(
            tooltip: l10n.tryAgain,
            onPressed: () => ref.invalidate(pushStatusProvider),
            icon: const Icon(Icons.refresh),
          ),
        ),
      ];
    } else if (status == null) {
      children = const [LinearProgressIndicator()];
    } else if (!status.available) {
      children = [
        if (status.unavailable == PushUnavailable.distributor) ...[
          note(
            l10n.notificationsUnavailableDistributor,
            action: TextButton(
              onPressed: () => ref.read(pushPlatformProvider).openServiceHelp(),
              child: Text(l10n.notificationsFindService),
            ),
          ),
          if (status.google == GooglePush.offered)
            note(
              l10n.notificationsGoogleOffer,
              action: TextButton(
                onPressed: _useGoogle,
                child: Text(l10n.notificationsGoogleUse),
              ),
            ),
        ] else
          note(switch (status.unavailable) {
            PushUnavailable.services => l10n.notificationsUnavailableServices,
            _ => l10n.notificationsUnavailableBuild,
          }),
      ];
    } else {
      final delivers = ref
          .watch(serverDeliversProvider(status.transport!))
          .value;
      final device = ref.watch(deviceNotificationsProvider);
      children = [
        if (status.google == GooglePush.used)
          ListTile(
            leading: const Icon(Icons.move_to_inbox_outlined),
            title: Text(l10n.notificationsService),
            subtitle: Text(l10n.notificationsGoogleName),
            // Choosing an app instead also stops using Google.
            trailing: status.hasOtherService
                ? TextButton(
                    onPressed: () => _chooseService(status),
                    child: Text(l10n.notificationsServiceChange),
                  )
                : TextButton(
                    onPressed: _stopGoogle,
                    child: Text(l10n.notificationsGoogleStop),
                  ),
          )
        else if (status.choosesService)
          ListTile(
            leading: const Icon(Icons.move_to_inbox_outlined),
            title: Text(
              status.service == null
                  ? l10n.notificationsServiceNone
                  : l10n.notificationsService,
            ),
            subtitle: status.service == null ? null : Text(status.service!),
            trailing: status.hasOtherService
                ? TextButton(
                    onPressed: () => _chooseService(status),
                    child: Text(
                      status.service == null
                          ? l10n.notificationsServiceChoose
                          : l10n.notificationsServiceChange,
                    ),
                  )
                : null,
          ),
        if (status.permission != PushPermission.granted)
          note(
            status.permission == PushPermission.ask
                ? l10n.notificationsAsk
                : l10n.notificationsBlocked,
            action: TextButton(
              onPressed: () => _allow(status.permission),
              child: Text(
                status.permission == PushPermission.ask
                    ? l10n.notificationsAllow
                    : l10n.notificationsOpenSettings,
              ),
            ),
          ),
        if (delivers == false) note(l10n.notificationsServerOff),
        ...switch (device) {
          AsyncValue(:final error?, hasValue: false) => [
            note(
              apiFailureMessage(l10n, error),
              action: IconButton(
                tooltip: l10n.tryAgain,
                onPressed: () => ref.invalidate(deviceNotificationsProvider),
                icon: const Icon(Icons.refresh),
              ),
            ),
          ],
          AsyncValue(hasValue: false) => [const LinearProgressIndicator()],
          AsyncValue(value: null) => [note(l10n.notificationsNotRegistered)],
          AsyncValue(value: final saved?) => _switches(l10n, _pending ?? saved),
        },
      ];
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ListTile(
              leading: const Icon(Icons.notifications_outlined),
              title: Text(
                l10n.notificationsTitle,
                style: theme.textTheme.titleMedium,
              ),
              subtitle: Text(l10n.notificationsHint),
            ),
            ...children,
          ],
        ),
      ),
    );
  }

  List<Widget> _switches(
    AppLocalizations l10n,
    DeviceNotificationsResponse settings,
  ) {
    final enabled = _pending == null;
    final anyOn =
        settings.newExpenses ||
        settings.changedExpenses ||
        settings.payments ||
        settings.newMembers ||
        settings.paymentReminders;
    return [
      SwitchListTile(
        title: Text(l10n.notifyAll),
        value: anyOn,
        onChanged: enabled
            ? (on) => _change(
                settings,
                (b) => b
                  ..newExpenses = on
                  ..changedExpenses = on
                  ..payments = on
                  ..newMembers = on
                  ..paymentReminders = on,
              )
            : null,
      ),
      const Divider(indent: 16, endIndent: 16),
      SwitchListTile(
        title: Text(l10n.notifyNewExpenses),
        value: settings.newExpenses,
        onChanged: enabled
            ? (on) => _change(settings, (b) => b.newExpenses = on)
            : null,
      ),
      SwitchListTile(
        title: Text(l10n.notifyChangedExpenses),
        value: settings.changedExpenses,
        onChanged: enabled
            ? (on) => _change(settings, (b) => b.changedExpenses = on)
            : null,
      ),
      SwitchListTile(
        title: Text(l10n.notifyPayments),
        value: settings.payments,
        onChanged: enabled
            ? (on) => _change(settings, (b) => b.payments = on)
            : null,
      ),
      SwitchListTile(
        title: Text(l10n.notifyNewMembers),
        value: settings.newMembers,
        onChanged: enabled
            ? (on) => _change(settings, (b) => b.newMembers = on)
            : null,
      ),
      SwitchListTile(
        title: Text(l10n.notifyPaymentReminders),
        value: settings.paymentReminders,
        onChanged: enabled
            ? (on) => _change(settings, (b) => b.paymentReminders = on)
            : null,
      ),
    ];
  }
}
