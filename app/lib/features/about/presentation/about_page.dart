import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:schplitt/core/widgets/settings_cards.dart';
import 'package:schplitt/features/about/data/app_info.dart';
import 'package:schplitt/features/legal/presentation/legal_links_view.dart';
import 'package:schplitt/l10n/app_localizations.dart';

final Uri _source = Uri.parse('https://github.com/schplitt-app/schplitt');

/// Opens [AboutPage] and shows the app's version.
class AboutCard extends ConsumerWidget {
  const AboutCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => SettingsCard(
    icon: Icons.info_outline,
    title: AppLocalizations.of(context).aboutTitle,
    summary: ref.watch(appInfoProvider).value?.version,
    onTap: () => openSettingsPage<void>(context, const AboutPage()),
  );
}

/// The versions a bug report needs, the operator's legal pages and the
/// licences.
class AboutPage extends ConsumerWidget {
  const AboutPage({super.key});

  Future<void> _copy(BuildContext context, String report) async {
    final messenger = ScaffoldMessenger.of(context);
    final message = AppLocalizations.of(context).aboutCopied;
    await Clipboard.setData(ClipboardData(text: report));
    messenger.showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final info = ref.watch(appInfoProvider).value;
    final server = ref.watch(serverVersionProvider);
    final serverVersion = server.value;
    return SettingsTopicPage(
      title: l10n.aboutTitle,
      children: [
        _Line(label: l10n.aboutAppVersion, value: info?.version),
        _Line(label: l10n.aboutVariant, value: info?.variant),
        _Line(
          label: l10n.aboutServerVersion,
          value: server.isLoading ? null : serverVersion ?? l10n.aboutUnknown,
        ),
        _Line(label: l10n.aboutSystem, value: info?.system),
        _Line(label: l10n.aboutDevice, value: info?.device),
        ListTile(
          leading: const Icon(Icons.copy_outlined),
          title: Text(l10n.aboutCopy),
          subtitle: Text(l10n.aboutCopyHint),
          enabled: info != null,
          onTap: info == null
              ? null
              : () => _copy(context, info.report(server: serverVersion)),
        ),
        const Padding(
          padding: EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: LegalLinksCard(),
        ),
        ListTile(
          leading: const Icon(Icons.code),
          title: Text(l10n.aboutSource),
          subtitle: Text(l10n.aboutLicenseOwn),
          trailing: const Icon(Icons.open_in_new),
          onTap: () => openLegalPage(context, _source),
        ),
        ListTile(
          leading: const Icon(Icons.description_outlined),
          title: Text(l10n.aboutLicenses),
          subtitle: Text(l10n.aboutLicensesHint),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => showLicensePage(
            context: context,
            useRootNavigator: true,
            applicationName: l10n.appName,
            applicationVersion: info?.version,
            applicationLegalese: 'MPL-2.0',
          ),
        ),
      ],
    );
  }
}

/// One detail; nothing while it is not known.
class _Line extends StatelessWidget {
  const _Line({required this.label, required this.value});

  final String label;
  final String? value;

  @override
  Widget build(BuildContext context) => switch (value) {
    null => const SizedBox.shrink(),
    final value => ListTile(title: Text(label), subtitle: Text(value)),
  };
}
