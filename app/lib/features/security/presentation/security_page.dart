import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:schplitt/core/api/api_client.dart';
import 'package:schplitt/core/api/api_failure.dart';
import 'package:schplitt/core/api/bearer_token_interceptor.dart';
import 'package:schplitt/core/auth/auth_config_client.dart';
import 'package:schplitt/core/auth/auth_controller.dart';
import 'package:schplitt/core/auth/auth_session.dart';
import 'package:schplitt/core/auth/authenticator.dart';
import 'package:schplitt/core/settings/server_url.dart';
import 'package:schplitt/core/widgets/settings_cards.dart';
import 'package:schplitt/features/account/data/account_repository.dart';
import 'package:schplitt/features/entries/presentation/form_parts.dart';
import 'package:schplitt/features/legal/presentation/legal_links_view.dart';
import 'package:schplitt/features/security/data/security_options.dart';
import 'package:schplitt/l10n/app_localizations.dart';
import 'package:schplitt_api/schplitt_api.dart';

/// How the user signs in: password, passkeys, authenticator apps and the
/// e-mail address. The identity provider keeps and changes them (ADR
/// 0002). Opened only when the server offers something.
class SecurityPage extends ConsumerStatefulWidget {
  const SecurityPage({super.key});

  @override
  ConsumerState<SecurityPage> createState() => _SecurityPageState();
}

class _SecurityPageState extends ConsumerState<SecurityPage> {
  /// The provider's page is open.
  bool _busy = false;

  /// The browser is, or may be, signed in at the provider with another
  /// account, whose passkeys only the provider's own page shows.
  bool _otherAccount = false;

  Future<void> _addPasskey(Map<String, String> parameters) {
    final l10n = AppLocalizations.of(context);
    return _change(
      parameters,
      done: l10n.passkeyAdded,
      cancelled: l10n.passkeyCancelled,
      failed: l10n.passkeyFailed,
      otherAccount: l10n.passkeyOtherAccount,
    );
  }

  Future<void> _deletePasskey(PasskeyResponse passkey) {
    final l10n = AppLocalizations.of(context);
    return _change(
      passkey.deletionParameters.toMap(),
      done: l10n.passkeyDeleted,
      cancelled: l10n.passkeyKept,
      failed: l10n.passkeyDeleteFailed,
      deletesPasskey: true,
    );
  }

  /// Opens the provider's page for what [parameters] ask for and says how
  /// it went. Without [otherAccount], the provider only lets the owner do
  /// it, so there is nothing to compare.
  Future<void> _change(
    Map<String, String> parameters, {
    required String done,
    String? cancelled,
    String? failed,
    String? otherAccount,
    bool deletesPasskey = false,
  }) => _run(
    (session) => _open(session, parameters, compare: otherAccount != null),
    done: done,
    cancelled: cancelled,
    failed: failed,
    otherAccount: otherAccount,
    deletesPasskey: deletesPasskey,
  );

  /// Signs the user in again and unlinks [account] then.
  Future<void> _unlink(LinkedAccountResponse account) async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await confirmDelete(
      context,
      l10n.securityUnlinkQuestion(account.name),
      title: l10n.securityUnlinkTitle(account.name),
      action: l10n.securityUnlink,
    );
    if (!confirmed || !mounted) return;
    final server = ref.read(serverUrlProvider);
    if (server == null) return;
    final authenticator = ref.read(authenticatorProvider);
    final configs = ref.read(authConfigClientProvider);
    final users = ref.read(apiProvider).getUsersApi();
    await _run(
      (session) async {
        final token = await authenticator.signInAgain(
          session,
          account.unlinkParameters.toMap(),
          config: await configs.fetch(server),
          server: server,
        );
        await users.unlinkAccount(
          provider: account.provider,
          extra: {BearerTokenInterceptor.tokenKey: token},
        );
      },
      done: l10n.securityUnlinkDone,
      // Nothing happened there yet, but the same way out helps.
      otherAccount: l10n.securityOtherAccountNothing,
    );
  }

  /// Runs [change], which opens the provider's page, and says how it went.
  Future<void> _run(
    Future<void> Function(AuthSession) change, {
    required String done,
    String? cancelled,
    String? failed,
    String? otherAccount,
    bool deletesPasskey = false,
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
      await change(session);
      message = done;
    } on SignInCancelledException {
      message = cancelled ?? l10n.securityCancelled;
    } on OtherAccountException {
      _otherAccount = true;
      message = otherAccount!;
    } on SignInFailedException catch (error) {
      _otherAccount = deletesPasskey && !error.unavailable;
      message = error.unavailable
          ? l10n.signInUnavailable
          : failed ?? l10n.securityFailed;
    } on DioException catch (error) {
      message = problemCodeOf(error) == 'last_sign_in_method'
          ? l10n.securityLinkedOnly
          : apiFailureMessage(l10n, error);
    } on Exception {
      // AppAuth reports some failures without details.
      message = failed ?? l10n.securityFailed;
    } finally {
      if (mounted) {
        setState(() => _busy = false);
        ref
          ..invalidate(passkeysProvider)
          ..invalidate(signInMethodsProvider)
          ..invalidate(linkedAccountsProvider)
          ..invalidate(meProvider);
      }
    }
    messenger.showSnackBar(SnackBar(content: Text(message)));
  }

  /// Ends whatever sign-in the browser has at the provider. The app's own
  /// stays, and so do changes it has not sent yet.
  Future<void> _signOutOfBrowser() async {
    final session = ref.read(authControllerProvider);
    if (session == null) return;
    setState(() => _busy = true);
    await ref.read(authenticatorProvider).signOutOfBrowser(session);
    if (mounted) {
      setState(() {
        _busy = false;
        _otherAccount = false;
      });
    }
  }

  Future<void> _open(
    AuthSession session,
    Map<String, String> parameters, {
    required bool compare,
  }) {
    final authenticator = ref.read(authenticatorProvider);
    return compare
        ? authenticator.changeAccount(session, parameters)
        : authenticator.deleteCredential(session, parameters);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final options =
        ref.watch(securityOptionsProvider).value ?? const SecurityOptions();
    return SettingsTopicPage(
      title: l10n.securityTitle,
      hint: l10n.securityHint,
      children: [
        // First, as the message about the other account names it.
        if (_otherAccount)
          ListTile(
            leading: const Icon(Icons.logout),
            title: Text(l10n.securityBrowserSignOut),
            subtitle: Text(l10n.securityBrowserSignOutHint),
            enabled: !_busy,
            onTap: _signOutOfBrowser,
          ),
        if (options.changePassword case final parameters?)
          ..._password(l10n, parameters),
        if (options.addPasskey case final parameters?)
          ..._passkeys(l10n, parameters, options.credentialsPage),
        if (options.addTotp case final parameters?)
          ..._totp(l10n, parameters, options.credentialsPage),
        ..._linked(l10n),
        if (options.changeEmail case final parameters?)
          ..._email(l10n, parameters),
        if (options.accountPage case final page?)
          ListTile(
            leading: const Icon(Icons.manage_accounts_outlined),
            title: Text(l10n.securityAccount),
            subtitle: Text(l10n.securityAccountHint),
            trailing: const Icon(Icons.open_in_new),
            onTap: () => openLegalPage(context, page),
          ),
      ],
    );
  }

  List<Widget> _password(
    AppLocalizations l10n,
    Map<String, String> parameters,
  ) {
    final methods = ref.watch(signInMethodsProvider).value;
    return [
      _Section(title: l10n.securityPassword, hint: l10n.securityPasswordHint),
      ListTile(
        leading: const Icon(Icons.password),
        title: Text(
          methods?.hasPassword ?? true
              ? l10n.securityPasswordChange
              : l10n.securityPasswordSet,
        ),
        enabled: !_busy,
        onTap: () => _change(
          parameters,
          done: l10n.securityPasswordChanged,
          otherAccount: l10n.securityOtherAccount,
        ),
      ),
    ];
  }

  List<Widget> _passkeys(
    AppLocalizations l10n,
    Map<String, String> parameters,
    Uri? manage,
  ) {
    final passkeys = ref.watch(passkeysProvider);
    return [
      _Section(title: l10n.passkeysTitle, hint: l10n.passkeysHint),
      for (final passkey in passkeys.value ?? const <PasskeyResponse>[])
        _CredentialTile(
          icon: Icons.key_outlined,
          name: passkey.name ?? l10n.passkeyUnnamed,
          createdAt: passkey.createdAt,
          onDelete: _busy ? null : () => _deletePasskey(passkey),
        ),
      ListTile(
        leading: const Icon(Icons.add),
        title: Text(l10n.passkeyAdd),
        enabled: !_busy,
        onTap: () => _addPasskey(parameters),
      ),
      // The list makes the provider's page needless, except for a
      // passkey on another account.
      if (manage != null &&
          (_otherAccount || (passkeys.hasValue && passkeys.value == null)))
        ListTile(
          leading: const Icon(Icons.key_outlined),
          title: Text(l10n.passkeysManage),
          trailing: const Icon(Icons.open_in_new),
          onTap: () => openLegalPage(context, manage),
        ),
    ];
  }

  List<Widget> _totp(
    AppLocalizations l10n,
    Map<String, String> parameters,
    Uri? manage,
  ) {
    final methods = ref.watch(signInMethodsProvider);
    final apps = methods.value?.totpApps;
    return [
      _Section(title: l10n.securityTotp, hint: l10n.securityTotpHint),
      for (final app in apps?.toList() ?? const <TotpAppResponse>[])
        _CredentialTile(
          icon: Icons.phonelink_lock_outlined,
          name: app.name ?? l10n.securityTotpUnnamed,
          createdAt: app.createdAt,
          onDelete: _busy
              ? null
              : () => _change(
                  app.deletionParameters.toMap(),
                  done: l10n.securityTotpDeleted,
                ),
        ),
      ListTile(
        leading: const Icon(Icons.add),
        title: Text(l10n.securityTotpAdd),
        enabled: !_busy,
        onTap: () => _change(
          parameters,
          done: l10n.securityTotpAdded,
          otherAccount: l10n.securityOtherAccount,
        ),
      ),
      if (methods.hasValue && methods.value == null)
        ListTile(
          leading: const Icon(Icons.info_outline),
          title: Text(
            manage == null ? l10n.securityTotpUnknown : l10n.securityTotpManage,
          ),
          subtitle: manage == null ? null : Text(l10n.securityTotpUnknown),
          trailing: manage == null ? null : const Icon(Icons.open_in_new),
          onTap: manage == null ? null : () => openLegalPage(context, manage),
        ),
    ];
  }

  List<Widget> _linked(AppLocalizations l10n) {
    final accounts = ref.watch(linkedAccountsProvider).value;
    if (accounts == null || accounts.isEmpty) return const [];
    return [
      _Section(title: l10n.securityLinkedTitle, hint: l10n.securityLinkedHint),
      for (final account in accounts)
        ListTile(
          leading: const Icon(Icons.link),
          title: Text(account.name),
          subtitle: !account.linked
              ? null
              : Text(
                  [
                    account.account ?? l10n.securityLinked,
                    if (!account.canUnlink) l10n.securityLinkedOnly,
                  ].join('\n'),
                ),
          trailing: switch (account) {
            LinkedAccountResponse(linked: false) => TextButton(
              onPressed: _busy
                  ? null
                  : () => _change(
                      account.linkParameters.toMap(),
                      done: l10n.securityLinkDone,
                      failed: l10n.securityLinkFailed,
                      otherAccount: l10n.securityOtherAccount,
                    ),
              child: Text(
                l10n.securityLink,
                semanticsLabel: l10n.securityLinkNamed(account.name),
              ),
            ),
            LinkedAccountResponse(canUnlink: true) => TextButton(
              onPressed: _busy ? null : () => _unlink(account),
              child: Text(
                l10n.securityUnlink,
                semanticsLabel: l10n.securityUnlinkNamed(account.name),
              ),
            ),
            _ => null,
          },
        ),
    ];
  }

  List<Widget> _email(AppLocalizations l10n, Map<String, String> parameters) {
    final email = ref.watch(meProvider).value?.email;
    return [
      _Section(title: l10n.securityEmail, hint: l10n.securityEmailHint),
      ListTile(
        leading: const Icon(Icons.alternate_email),
        title: Text(l10n.securityEmailChange),
        subtitle: email == null ? null : Text(email),
        enabled: !_busy,
        onTap: () => _change(
          parameters,
          done: l10n.securityEmailChanged,
          // The provider sends the mail and stays open, so whoever closes
          // it may well have changed the address.
          cancelled: l10n.securityEmailClosed,
          otherAccount: l10n.securityOtherAccount,
        ),
      ),
    ];
  }
}

/// The heading of one way to sign in.
class _Section extends StatelessWidget {
  const _Section({required this.title, required this.hint});

  final String title;
  final String hint;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            header: true,
            child: Text(title, style: theme.textTheme.titleMedium),
          ),
          const SizedBox(height: 4),
          Text(
            hint,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

/// A passkey or an authenticator app.
class _CredentialTile extends StatelessWidget {
  const _CredentialTile({
    required this.icon,
    required this.name,
    required this.createdAt,
    required this.onDelete,
  });

  final IconData icon;
  final String name;
  final DateTime? createdAt;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toString();
    return ListTile(
      leading: Icon(icon),
      title: Text(name),
      subtitle: switch (createdAt) {
        final date? => Text(
          l10n.passkeySince(DateFormat.yMMMd(locale).format(date.toLocal())),
        ),
        null => null,
      },
      trailing: IconButton(
        icon: const Icon(Icons.delete_outline),
        tooltip: l10n.passkeyDelete(name),
        onPressed: onDelete,
      ),
    );
  }
}
