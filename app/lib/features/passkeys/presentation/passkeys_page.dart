import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:schplitt/core/auth/auth_controller.dart';
import 'package:schplitt/core/auth/auth_session.dart';
import 'package:schplitt/core/auth/authenticator.dart';
import 'package:schplitt/core/widgets/settings_cards.dart';
import 'package:schplitt/features/legal/presentation/legal_links_view.dart';
import 'package:schplitt/features/passkeys/data/passkey_options.dart';
import 'package:schplitt/l10n/app_localizations.dart';
import 'package:schplitt_api/schplitt_api.dart';

/// The user's passkeys at the identity provider, which adds and deletes
/// them (ADR 0002). Opened only when the server offers it.
class PasskeysPage extends ConsumerStatefulWidget {
  const PasskeysPage({super.key});

  @override
  ConsumerState<PasskeysPage> createState() => _PasskeysPageState();
}

class _PasskeysPageState extends ConsumerState<PasskeysPage> {
  /// The provider's page is open.
  bool _busy = false;

  /// The browser is, or may be, signed in at the provider with another
  /// account, which only the provider's own page shows.
  bool _otherAccount = false;

  Future<void> _add(PasskeyOptions options) {
    final l10n = AppLocalizations.of(context);
    return _change(
      (authenticator, session) =>
          authenticator.addPasskey(session, options.parameters),
      done: l10n.passkeyAdded,
      cancelled: l10n.passkeyCancelled,
      failed: l10n.passkeyFailed,
    );
  }

  Future<void> _delete(PasskeyResponse passkey) {
    final l10n = AppLocalizations.of(context);
    return _change(
      (authenticator, session) => authenticator.deletePasskey(
        session,
        passkey.deletionParameters.toMap(),
      ),
      done: l10n.passkeyDeleted,
      cancelled: l10n.passkeyKept,
      failed: l10n.passkeyDeleteFailed,
      deleting: true,
    );
  }

  /// Opens the provider's page for [change] and says how it went.
  Future<void> _change(
    Future<void> Function(Authenticator, AuthSession) change, {
    required String done,
    required String cancelled,
    required String failed,
    bool deleting = false,
  }) async {
    final session = ref.read(authControllerProvider);
    if (session == null) return;
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    setState(() {
      _busy = true;
      _otherAccount = false;
    });
    String message;
    try {
      await change(ref.read(authenticatorProvider), session);
      message = done;
    } on SignInCancelledException {
      message = cancelled;
    } on PasskeyOfOtherAccountException {
      _otherAccount = true;
      message = l10n.passkeyOtherAccount;
    } on SignInFailedException catch (error) {
      _otherAccount = deleting && !error.unavailable;
      message = error.unavailable ? l10n.signInUnavailable : failed;
    } on Exception {
      // AppAuth reports some failures without details.
      message = failed;
    } finally {
      if (mounted) {
        setState(() => _busy = false);
        ref.invalidate(passkeysProvider);
      }
    }
    messenger.showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final options = ref.watch(passkeyOptionsProvider).value;
    final l10n = AppLocalizations.of(context);
    final passkeys = ref.watch(passkeysProvider);
    final dates = DateFormat.yMMMd(Localizations.localeOf(context).toString());
    return SettingsTopicPage(
      title: l10n.passkeysTitle,
      hint: l10n.passkeysHint,
      children: [
        ListTile(
          leading: const Icon(Icons.add),
          title: Text(l10n.passkeyAdd),
          enabled: !_busy && options != null,
          onTap: options == null ? null : () => _add(options),
        ),
        for (final passkey in passkeys.value ?? const <PasskeyResponse>[])
          _PasskeyTile(
            name: passkey.name ?? l10n.passkeyUnnamed,
            added: switch (passkey.createdAt) {
              final date? => l10n.passkeySince(dates.format(date.toLocal())),
              null => null,
            },
            onDelete: _busy ? null : () => _delete(passkey),
          ),
        // The list makes the provider's page needless, except for a
        // passkey on another account.
        if (options?.manageUrl case final page?
            when _otherAccount || (passkeys.hasValue && passkeys.value == null))
          ListTile(
            leading: const Icon(Icons.key_outlined),
            title: Text(l10n.passkeysManage),
            trailing: const Icon(Icons.open_in_new),
            onTap: () => openLegalPage(context, page),
          ),
      ],
    );
  }
}

class _PasskeyTile extends StatelessWidget {
  const _PasskeyTile({
    required this.name,
    required this.added,
    required this.onDelete,
  });

  final String name;
  final String? added;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) => ListTile(
    leading: const Icon(Icons.key_outlined),
    title: Text(name),
    subtitle: switch (added) {
      final added? => Text(added),
      null => null,
    },
    trailing: IconButton(
      icon: const Icon(Icons.delete_outline),
      tooltip: AppLocalizations.of(context).passkeyDelete(name),
      onPressed: onDelete,
    ),
  );
}
