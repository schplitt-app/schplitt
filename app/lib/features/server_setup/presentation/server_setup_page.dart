import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:schplitt/core/api/api_failure.dart';
import 'package:schplitt/core/auth/auth_config_client.dart';
import 'package:schplitt/core/layout/adaptive_shell.dart';
import 'package:schplitt/core/layout/up_page.dart';
import 'package:schplitt/core/router.dart';
import 'package:schplitt/core/settings/server_address.dart';
import 'package:schplitt/core/settings/server_url.dart';
import 'package:schplitt/features/auth/presentation/guest_mode.dart';
import 'package:schplitt/l10n/app_localizations.dart';

/// Prefills the address, e.g. `--dart-define=SCHPLITT_SERVER=http://localhost:5173`
/// in development.
const _suggestedServer = String.fromEnvironment('SCHPLITT_SERVER');

/// Asks for the server's address and checks that a Schplitt server answers
/// there before keeping it.
class ServerSetupPage extends ConsumerStatefulWidget {
  const ServerSetupPage({super.key, this.up});

  /// Where back leads; see [UpPage.up].
  final String? up;

  @override
  ConsumerState<ServerSetupPage> createState() => _ServerSetupPageState();
}

class _ServerSetupPageState extends ConsumerState<ServerSetupPage> {
  late final _address = TextEditingController(
    text: ref.read(serverUrlProvider)?.toString() ?? _suggestedServer,
  );
  String? _error;
  bool _checking = false;

  @override
  void dispose() {
    _address.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final l10n = AppLocalizations.of(context);
    final Uri server;
    switch (parseServerAddress(_address.text, allowHttp: kDebugMode)) {
      case ValidServerAddress(:final uri):
        server = uri;
      case InvalidServerAddress(error: ServerAddressError.insecure):
        setState(() => _error = l10n.serverAddressInsecure);
        return;
      case InvalidServerAddress(error: ServerAddressError.invalid):
        setState(() => _error = l10n.serverAddressInvalid);
        return;
    }

    setState(() {
      _checking = true;
      _error = null;
    });
    String? error;
    try {
      await ref.read(authConfigClientProvider).fetch(server);
    } on NotSchplittServerException {
      error = l10n.serverNotSchplitt;
    } on Exception catch (exception) {
      error = apiFailureMessage(l10n, exception);
    }
    if (!mounted) return;
    if (error != null) {
      setState(() {
        _checking = false;
        _error = error;
      });
      return;
    }
    await ref.read(serverUrlProvider.notifier).set(server);
    if (!mounted) return;
    setState(() => _checking = false);
    // Signed out, the setup stays open (to come back to it from the
    // sign-in), so move on ourselves; signed in, the router leaves anyway.
    context.go(Routes.afterSetup(GoRouter.of(context).state.uri));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return UpPage(
      up: widget.up,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ReadableWidth(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // The bar with the arrow takes this room.
                if (widget.up == null) const SizedBox(height: 32),
                Text(
                  l10n.serverSetupTitle,
                  style: theme.textTheme.headlineSmall,
                ),
                const SizedBox(height: 12),
                Text(
                  l10n.serverSetupIntro,
                  style: theme.textTheme.bodyLarge?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 24),
                TextField(
                  controller: _address,
                  enabled: !_checking,
                  keyboardType: TextInputType.url,
                  autocorrect: false,
                  textInputAction: TextInputAction.go,
                  onSubmitted: (_) => _submit(),
                  decoration: InputDecoration(
                    labelText: l10n.serverAddress,
                    hintText: l10n.serverAddressHint,
                    errorText: _error,
                    errorMaxLines: 3,
                  ),
                ),
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: _checking ? null : _submit,
                  child: _checking
                      ? const SizedBox.square(
                          dimension: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(l10n.serverContinue),
                ),
                UseWithoutAccountButton(enabled: !_checking),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
