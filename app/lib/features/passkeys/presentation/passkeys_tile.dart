import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:schplitt/core/auth/auth_controller.dart';
import 'package:schplitt/core/auth/authenticator.dart';
import 'package:schplitt/features/legal/presentation/legal_links_view.dart';
import 'package:schplitt/features/passkeys/data/passkey_options.dart';
import 'package:schplitt/l10n/app_localizations.dart';

/// Adds a passkey at the identity provider and links to its page to manage
/// them (ADR 0002). Shown only when the server offers it.
class PasskeysTile extends ConsumerStatefulWidget {
  const PasskeysTile({super.key});

  @override
  ConsumerState<PasskeysTile> createState() => _PasskeysTileState();
}

class _PasskeysTileState extends ConsumerState<PasskeysTile> {
  /// The provider's page is open.
  bool _adding = false;

  Future<void> _add(PasskeyOptions options) async {
    final session = ref.read(authControllerProvider);
    if (session == null) return;
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _adding = true);
    String message;
    try {
      await ref
          .read(authenticatorProvider)
          .addPasskey(session, options.parameters);
      message = l10n.passkeyAdded;
    } on SignInCancelledException {
      message = l10n.passkeyCancelled;
    } on PasskeyOfOtherAccountException {
      message = l10n.passkeyOtherAccount;
    } on SignInFailedException catch (error) {
      message = error.unavailable ? l10n.signInUnavailable : l10n.passkeyFailed;
    } on Exception {
      // AppAuth reports some failures without details.
      message = l10n.passkeyFailed;
    } finally {
      if (mounted) setState(() => _adding = false);
    }
    messenger.showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final options = ref.watch(passkeyOptionsProvider).value;
    if (options == null) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context);
    return Column(
      children: [
        ListTile(
          leading: const Icon(Icons.fingerprint),
          title: Text(l10n.passkeyAdd),
          subtitle: Text(l10n.passkeysHint),
          enabled: !_adding,
          onTap: () => _add(options),
        ),
        if (options.manageUrl case final page?)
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
