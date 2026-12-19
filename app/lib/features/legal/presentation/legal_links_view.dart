import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:schplitt/core/widgets/settings_cards.dart';
import 'package:schplitt/features/legal/data/legal_links.dart';
import 'package:schplitt/l10n/app_localizations.dart';
import 'package:url_launcher/url_launcher.dart';

/// Opens [page] in the browser; says so if no app can.
Future<void> openLegalPage(BuildContext context, Uri page) async {
  final failed = AppLocalizations.of(context).linkOpenFailed;
  final messenger = ScaffoldMessenger.maybeOf(context);
  var opened = false;
  try {
    opened = await launchUrl(page, mode: LaunchMode.externalApplication);
  } on Exception {
    opened = false;
  }
  if (!opened) messenger?.showSnackBar(SnackBar(content: Text(failed)));
}

/// The server's privacy policy and legal notice as a card of list tiles,
/// for the account page; nothing if the server names neither.
class LegalLinksCard extends ConsumerWidget {
  const LegalLinksCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final links = ref.watch(legalLinksProvider).value;
    if (links == null || links.isEmpty) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context);
    return SettingsFrame(
      child: Column(
        children: [
          if (links.privacyPolicy case final page?)
            ListTile(
              leading: const Icon(Icons.privacy_tip_outlined),
              title: Text(l10n.privacyPolicy),
              trailing: const Icon(Icons.open_in_new),
              onTap: () => openLegalPage(context, page),
            ),
          if (links.legalNotice case final page?)
            ListTile(
              leading: const Icon(Icons.info_outline),
              title: Text(l10n.legalNotice),
              trailing: const Icon(Icons.open_in_new),
              onTap: () => openLegalPage(context, page),
            ),
        ],
      ),
    );
  }
}

/// The same links as small text buttons in a row, for the sign-in page.
class LegalLinksRow extends ConsumerWidget {
  const LegalLinksRow({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final links = ref.watch(legalLinksProvider).value;
    if (links == null || links.isEmpty) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context);
    return Semantics(
      container: true,
      label: l10n.legalLinks,
      child: Wrap(
        alignment: WrapAlignment.center,
        children: [
          if (links.privacyPolicy case final page?)
            TextButton(
              onPressed: () => openLegalPage(context, page),
              child: Text(l10n.privacyPolicy),
            ),
          if (links.legalNotice case final page?)
            TextButton(
              onPressed: () => openLegalPage(context, page),
              child: Text(l10n.legalNotice),
            ),
        ],
      ),
    );
  }
}
