import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:schplitt/core/auth/auth_controller.dart';
import 'package:schplitt/core/layout/adaptive_shell.dart';
import 'package:schplitt/core/push/push_platform.dart';
import 'package:schplitt/core/router.dart';
import 'package:schplitt/core/settings/device_settings.dart';
import 'package:schplitt/core/settings/server_url.dart';
import 'package:schplitt/core/sync/sync_store.dart';
import 'package:schplitt/core/widgets/error_view.dart';
import 'package:schplitt/core/widgets/settings_cards.dart';
import 'package:schplitt/features/about/presentation/about_page.dart';
import 'package:schplitt/features/account/data/account_repository.dart';
import 'package:schplitt/features/account/presentation/appearance_page.dart';
import 'package:schplitt/features/account/presentation/delete_account_form.dart';
import 'package:schplitt/features/account/presentation/profile_form.dart';
import 'package:schplitt/features/ai_apps/presentation/ai_apps_card.dart';
import 'package:schplitt/features/auth/presentation/guest_mode.dart';
import 'package:schplitt/features/notifications/data/notification_settings.dart';
import 'package:schplitt/features/notifications/presentation/notification_settings_page.dart';
import 'package:schplitt/features/payee/presentation/payment_details_form.dart';
import 'package:schplitt/features/security/data/security_options.dart';
import 'package:schplitt/features/security/presentation/security_page.dart';
import 'package:schplitt/l10n/app_localizations.dart';
import 'package:schplitt_api/schplitt_api.dart';

/// The account and this device's settings as cards, each opening a page of
/// its own, the server, signing out and deleting the account.
class AccountPage extends ConsumerWidget {
  const AccountPage({super.key});

  Future<void> _signOut(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final message = l10n.signOutFailed;
    // Signing out empties the offline store, unpushed changes included.
    final pending = ref.read(pendingCountProvider).value ?? 0;
    if (pending > 0) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(l10n.signOutPendingTitle),
          content: Text(l10n.signOutPendingBody(pending)),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: Text(l10n.cancel),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: Text(l10n.signOutAnyway),
            ),
          ],
        ),
      );
      if (confirmed != true) return;
    }
    final revoked = await ref.read(authControllerProvider.notifier).signOut();
    if (!revoked) messenger.showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _deleteAccount(BuildContext context, WidgetRef ref) async {
    // Forgetting the account leaves this page, so everything it needs
    // afterwards is taken now.
    final auth = ref.read(authControllerProvider.notifier);
    final messenger = ScaffoldMessenger.of(context);
    final message = AppLocalizations.of(context).accountDeleted;
    final deleted = await showDeleteAccountForm(context);
    if (deleted == null) return;
    await auth.accountDeleted(signOutAtProvider: !deleted.providerAccount);
    messenger.showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _editProfile(BuildContext context, MeResponse me) async {
    final messenger = ScaffoldMessenger.of(context);
    final message = AppLocalizations.of(context).profileSaved;
    if (await showProfileForm(context, me) ?? false) {
      messenger.showSnackBar(SnackBar(content: Text(message)));
    }
  }

  Future<void> _editPayee(BuildContext context, MeResponse me) async {
    final messenger = ScaffoldMessenger.of(context);
    final message = AppLocalizations.of(context).payeeSaved;
    if (await showPaymentDetailsForm(context, me.paymentDetails) ?? false) {
      messenger.showSnackBar(SnackBar(content: Text(message)));
    }
  }

  /// What is saved, by kind, e.g. "PayPal.Me · IBAN".
  static String _payeeSummary(AppLocalizations l10n, MeResponse me) {
    final details = me.paymentDetails;
    final saved = [
      if (details?.paypalMe != null) 'PayPal.Me',
      if (details?.iban != null) l10n.payeeIban,
      if (details?.wero != null) l10n.payeeWero,
    ];
    return saved.isEmpty ? l10n.payeeNone : saved.join(' · ');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final signedIn = ref.watch(
      authControllerProvider.select((session) => session != null),
    );
    // Guest mode (ADR 0007): no account to show.
    if (!signedIn) return const _GuestAccountPage();
    final me = ref.watch(meProvider);
    final server = ref.watch(serverUrlProvider);
    // Known before signing out is tapped.
    ref.watch(pendingCountProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.accountTitle)),
      body: switch (me) {
        AsyncValue(:final error?, hasValue: false) => ErrorView(
          error: error,
          onRetry: () => ref.invalidate(meProvider),
        ),
        AsyncValue(:final value) => ReadableWidth(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              SettingsCard(
                icon: Icons.person_outline,
                title: l10n.profileTitle,
                summary: value == null
                    ? l10n.loading
                    : '${value.displayName} · ${value.defaultCurrency}',
                onTap: value == null
                    ? null
                    : () => _editProfile(context, value),
              ),
              // Servers before 0.1.0-rc.10 send none and could not save
              // them.
              if (value?.paymentDetails != null)
                SettingsCard(
                  icon: Icons.account_balance_outlined,
                  title: l10n.payeeTitle,
                  summary: _payeeSummary(l10n, value!),
                  onTap: () => _editPayee(context, value),
                ),
              if (ref.watch(deviceSettingsProvider).guestMode)
                const SettingsFrame(child: _GuestNameTile()),
              const _AppearanceCard(),
              const _NotificationsCard(),
              if (ref.watch(securityOptionsProvider).value != null)
                SettingsCard(
                  icon: Icons.shield_outlined,
                  title: l10n.securityTitle,
                  summary: l10n.securitySummary,
                  onTap: () =>
                      openSettingsPage<void>(context, const SecurityPage()),
                ),
              const AiAppsCard(),
              SettingsFrame(
                child: ListTile(
                  leading: const Icon(Icons.dns_outlined),
                  title: Text(
                    l10n.accountServer,
                    style: theme.textTheme.titleMedium,
                  ),
                  subtitle: Text(server?.toString() ?? ''),
                ),
              ),
              const AboutCard(),
              const SettingsDivider(),
              SettingsCard(
                icon: Icons.logout,
                title: l10n.signOut,
                opensPage: false,
                onTap: () => _signOut(context, ref),
              ),
              SettingsCard(
                icon: Icons.delete_forever_outlined,
                title: l10n.accountDeleteTitle,
                opensPage: false,
                danger: true,
                onTap: value == null
                    ? null
                    : () => _deleteAccount(context, ref),
              ),
            ],
          ),
        ),
      },
    );
  }
}

/// Signed out in guest mode: the name in local groups, the way to a
/// server, and this device's settings.
class _GuestAccountPage extends ConsumerWidget {
  const _GuestAccountPage();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final server = ref.watch(serverUrlProvider);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.accountTitle)),
      body: ReadableWidth(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              child: Column(
                children: [
                  const _GuestNameTile(),
                  const Divider(indent: 16, endIndent: 16),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          l10n.guestAccountHint,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 12),
                        FilledButton.icon(
                          onPressed: () => context.go(
                            Routes.connect(
                              hasServer: server != null,
                              from: GoRouter.of(context).state.uri,
                            ),
                          ),
                          icon: const Icon(Icons.login),
                          label: Text(l10n.guestConnect),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            const _AppearanceCard(),
            const AboutCard(),
          ],
        ),
      ),
    );
  }
}

/// Light or dark, colour and language of this device, with their page.
class _AppearanceCard extends ConsumerWidget {
  const _AppearanceCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final settings = ref.watch(deviceSettingsProvider);
    return SettingsCard(
      icon: Icons.palette_outlined,
      title: l10n.appearance,
      summary: [
        themeLabel(l10n, settings.themeMode),
        accentLabel(l10n, settings.accent),
        languageLabel(l10n, settings.language),
      ].join(' · '),
      onTap: () => openSettingsPage<void>(context, const AppearancePage()),
    );
  }
}

/// This device's notifications, saying so if none can arrive.
class _NotificationsCard extends ConsumerWidget {
  const _NotificationsCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final status = ref.watch(pushStatusProvider).value;
    final arrive =
        status == null ||
        (status.available && status.permission == PushPermission.granted);
    return SettingsCard(
      icon: Icons.notifications_outlined,
      title: l10n.notificationsTitle,
      summary: arrive
          ? l10n.notificationsSummary
          : l10n.notificationsSummaryOff,
      onTap: () =>
          openSettingsPage<void>(context, const NotificationSettingsPage()),
    );
  }
}

/// The user's name in local groups, which a tap changes.
class _GuestNameTile extends ConsumerWidget {
  const _GuestNameTile();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final name = ref.watch(deviceSettingsProvider).guestName;
    return ListTile(
      leading: const Icon(Icons.smartphone_outlined),
      title: Text(l10n.guestNameTitle),
      subtitle: Text(name ?? l10n.guestNameDefault),
      trailing: const Icon(Icons.edit_outlined),
      onTap: () => askGuestName(context, ref),
    );
  }
}
