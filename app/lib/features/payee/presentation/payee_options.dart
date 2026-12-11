import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:schplitt/core/api/api_failure.dart';
import 'package:schplitt/core/theme/schplitt_colors.dart';
import 'package:schplitt/features/payee/data/payee_repository.dart';
import 'package:schplitt/features/payee/domain/payee_rules.dart';
import 'package:schplitt/l10n/app_localizations.dart';
import 'package:url_launcher/url_launcher.dart';

/// Where [name] wants to be paid back, under a transfer the user makes
/// (ADR 0011): fetched when shown, kept only while shown. Shows nothing
/// while it loads or if they saved nothing.
class PayeeOptions extends ConsumerWidget {
  const PayeeOptions({
    required this.groupId,
    required this.memberId,
    required this.name,
    required this.amount,
    required this.amountText,
    super.key,
  });

  final String groupId;
  final String memberId;
  final String name;

  /// The open amount as typed into a form, e.g. "45,50", to paste.
  final String amount;

  /// The open amount with its currency, as shown.
  final String amountText;

  Future<void> _copy(BuildContext context, String text) async {
    final messenger = ScaffoldMessenger.of(context);
    final copied = AppLocalizations.of(context).payeeCopied;
    await Clipboard.setData(ClipboardData(text: text));
    messenger.showSnackBar(SnackBar(content: Text(copied)));
  }

  Future<void> _open(BuildContext context, Uri link) async {
    final messenger = ScaffoldMessenger.of(context);
    final failed = AppLocalizations.of(context).payeeOpenFailed;
    if (!await launchUrl(link, mode: LaunchMode.externalApplication)) {
      messenger.showSnackBar(SnackBar(content: Text(failed)));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.extension<SchplittColors>()!;
    final muted = theme.textTheme.bodySmall?.copyWith(color: colors.muted);
    final details = ref.watch(
      paymentDetailsProvider((groupId: groupId, memberId: memberId)),
    );
    if (details case AsyncValue(:final error?, hasValue: false)) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(0, 4, 8, 4),
        child: Text(
          apiFailureOf(error) == ApiFailure.offline
              ? l10n.payeeOffline
              : apiFailureMessage(l10n, error),
          style: muted,
        ),
      );
    }
    final found = details.value;
    if (found == null) return const SizedBox.shrink();

    final paypal = switch (found.paypalMe) {
      final name? when paypalMeName(name) != null => paypalMeLink(name),
      _ => null,
    };
    return Container(
      margin: const EdgeInsets.fromLTRB(0, 8, 8, 4),
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 4),
      decoration: BoxDecoration(
        color: colors.sunken,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Semantics(
        container: true,
        label: l10n.payeeOf(name),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l10n.payeeOf(name), style: theme.textTheme.titleSmall),
            if (found.iban case final iban?) ...[
              const SizedBox(height: 4),
              SelectableText(
                '${l10n.payeeIban}: ${formatIban(iban)}',
                style: theme.textTheme.bodyMedium,
              ),
              if (found.accountHolder case final holder?)
                Text(l10n.payeeHolderLine(holder), style: muted),
            ],
            if (found.wero case final wero?) ...[
              const SizedBox(height: 4),
              SelectableText(
                '${l10n.payeeWero}: $wero',
                style: theme.textTheme.bodyMedium,
              ),
            ],
            Wrap(
              spacing: 4,
              children: [
                // Schplitt builds the link from the name: never another
                // address.
                if (paypal != null)
                  TextButton.icon(
                    onPressed: () => _open(context, paypal),
                    icon: const Icon(Icons.open_in_new),
                    label: Text(l10n.payeePayPaypal),
                  ),
                if (found.iban case final iban?)
                  TextButton.icon(
                    onPressed: () => _copy(context, iban),
                    icon: const Icon(Icons.copy),
                    label: Text(l10n.payeeCopyIban),
                  ),
                if (found.wero case final wero?)
                  TextButton.icon(
                    onPressed: () => _copy(context, wero),
                    icon: const Icon(Icons.copy),
                    label: Text(l10n.payeeCopyWero),
                  ),
                TextButton.icon(
                  onPressed: () => _copy(context, amount),
                  icon: const Icon(Icons.copy),
                  label: Text('${l10n.payeeCopyAmount} ($amountText)'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
