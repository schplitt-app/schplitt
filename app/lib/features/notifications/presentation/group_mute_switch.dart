import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:schplitt/core/api/api_failure.dart';
import 'package:schplitt/features/members/presentation/members_tab.dart';
import 'package:schplitt/features/notifications/data/notification_settings.dart';
import 'package:schplitt/l10n/app_localizations.dart';

/// Mutes and unmutes the group for the user (ADR 0008); applies at once.
class GroupMuteSwitch extends ConsumerStatefulWidget {
  const GroupMuteSwitch({required this.groupId, super.key});

  final String groupId;

  @override
  ConsumerState<GroupMuteSwitch> createState() => _GroupMuteSwitchState();
}

class _GroupMuteSwitchState extends ConsumerState<GroupMuteSwitch> {
  /// The setting while a change is on its way.
  bool? _pending;

  Future<void> _set({required bool muted}) async {
    setState(() => _pending = muted);
    await runOnline(
      context,
      () => ref
          .read(notificationSettingsProvider)
          .setMuted(widget.groupId, muted: muted),
    );
    if (mounted) setState(() => _pending = null);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final muted = ref.watch(groupMutedProvider(widget.groupId));
    if (muted case AsyncValue(:final error?, hasValue: false)) {
      return ListTile(
        leading: const Icon(Icons.notifications_off_outlined),
        title: Text(l10n.groupMuteTitle),
        subtitle: Text(apiFailureMessage(l10n, error)),
        trailing: IconButton(
          tooltip: l10n.tryAgain,
          onPressed: () => ref.invalidate(groupMutedProvider(widget.groupId)),
          icon: const Icon(Icons.refresh),
        ),
      );
    }
    final value = _pending ?? muted.value;
    return SwitchListTile(
      secondary: const Icon(Icons.notifications_off_outlined),
      title: Text(l10n.groupMuteTitle),
      subtitle: Text(l10n.groupMuteHint),
      value: value ?? false,
      onChanged: value == null || _pending != null
          ? null
          : (on) => _set(muted: on),
    );
  }
}
