import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:schplitt/core/format/names.dart';
import 'package:schplitt/core/router.dart';
import 'package:schplitt/core/settings/device_settings.dart';
import 'package:schplitt/core/widgets/name_dialog.dart';
import 'package:schplitt/features/groups/data/local_groups.dart';
import 'package:schplitt/l10n/app_localizations.dart';

/// Asks for the user's name in local groups and keeps it, renaming the
/// user's member in every local group (ADR 0007). Returns whether the
/// user gave one.
Future<bool> askGuestName(BuildContext context, WidgetRef ref) async {
  final l10n = AppLocalizations.of(context);
  final name = await showNameDialog(
    context,
    title: l10n.guestNameTitle,
    submit: l10n.save,
    description: l10n.guestNameDescription,
    initial:
        ref.read(deviceSettingsProvider).guestName ?? l10n.guestNameDefault,
    validator: (name) => isValidName(name) ? null : l10n.memberNameInvalid,
  );
  if (name == null) return false;
  await ref.read(deviceSettingsProvider.notifier).setGuestName(name);
  await ref.read(localGroupsProvider).renameMe(name);
  return true;
}

/// Starts guest mode: the name, then the groups on this device; in guest
/// mode already, straight back to them.
Future<void> useWithoutAccount(BuildContext context, WidgetRef ref) async {
  final router = GoRouter.of(context);
  if (ref.read(deviceSettingsProvider).guestMode ||
      await askGuestName(context, ref)) {
    router.go(Routes.groups);
  }
}

/// "Use without an account", for the setup and the sign-in page.
class UseWithoutAccountButton extends ConsumerWidget {
  const UseWithoutAccountButton({this.enabled = true, super.key});

  final bool enabled;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 24),
        const Divider(),
        const SizedBox(height: 16),
        Text(
          l10n.guestModeHint,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 12),
        OutlinedButton(
          onPressed: enabled ? () => useWithoutAccount(context, ref) : null,
          child: Text(
            ref.watch(deviceSettingsProvider).guestMode
                ? l10n.guestModeContinue
                : l10n.guestModeStart,
          ),
        ),
      ],
    );
  }
}
