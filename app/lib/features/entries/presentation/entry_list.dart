import 'package:material_ui/material_ui.dart';
import 'package:schplitt/core/db/app_database.dart';
import 'package:schplitt/core/format/dates.dart';
import 'package:schplitt/core/format/money.dart';
import 'package:schplitt/core/theme/schplitt_colors.dart';
import 'package:schplitt/features/entries/data/entries_repository.dart';
import 'package:schplitt/features/entries/domain/rates.dart';
import 'package:schplitt/features/entries/presentation/labels.dart';
import 'package:schplitt/l10n/app_localizations.dart';

/// What a group's list needs to show its entries.
class EntryContext {
  EntryContext({
    required this.group,
    required this.names,
    required this.categories,
    required this.minorUnits,
    required this.locale,
  });

  final GroupRow group;
  final MemberNames names;
  final Map<String, CategoryRow> categories;
  final Map<String, int> minorUnits;
  final String locale;

  String money(int minor, String currency) =>
      formatMoney(minor, currency, decimalsOf(minorUnits, currency), locale);

  String base(int minor) => money(minor, group.baseCurrency);
}

/// The entries under a heading per day, as list items.
List<Widget> entryListItems(
  BuildContext context,
  List<Entry> entries,
  EntryContext data, {
  required ValueChanged<Entry> onTap,
  int? currentYear,
}) {
  final theme = Theme.of(context);
  final year = currentYear ?? DateTime.now().year;
  final items = <Widget>[];
  String? day;
  for (final entry in entries) {
    if (entry.date != day) {
      day = entry.date;
      items.add(
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 4),
          child: Text(
            dayLabel(entry.date, data.locale, currentYear: year),
            style: theme.textTheme.labelLarge?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      );
    }
    items.add(switch (entry) {
      ExpenseEntry() => _ExpenseTile(
        entry: entry,
        data: data,
        onTap: () => onTap(entry),
      ),
      PaymentEntry() => _PaymentTile(
        entry: entry,
        data: data,
        onTap: () => onTap(entry),
      ),
    });
  }
  return items;
}

class _ExpenseTile extends StatelessWidget {
  const _ExpenseTile({
    required this.entry,
    required this.data,
    required this.onTap,
  });

  final ExpenseEntry entry;
  final EntryContext data;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.extension<SchplittColors>()!;
    final expense = entry.expense;
    final me = data.group.me;
    final category = expense.categoryId == null
        ? null
        : data.categories[expense.categoryId];

    // What the expense means for the user, in the base currency: what
    // they paid against their share.
    final share = entry.baseShareOf(me);
    final paid = entry.basePaidBy(me);
    final (String mine, Color tone) = switch (paid - share) {
      final back when back > 0 => (
        l10n.entryYouGet(data.base(back)),
        colors.gets,
      ),
      final back when paid > 0 && back < 0 => (
        l10n.entryYouOwe(data.base(-back)),
        colors.owes,
      ),
      _ when paid > 0 => (l10n.entryYourShare(data.base(share)), colors.muted),
      _ when share > 0 => (l10n.entryYourShare(data.base(share)), colors.owes),
      _ => (l10n.entryNotInvolved, colors.muted),
    };

    return ListTile(
      minTileHeight: 64,
      onTap: onTap,
      leading: CircleAvatar(
        backgroundColor: colors.sunken,
        foregroundColor: colors.accent,
        child: Icon(
          categoryIcon(category),
          semanticLabel: categoryName(l10n, category),
        ),
      ),
      title: Text(
        expense.title,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: theme.textTheme.titleMedium,
      ),
      subtitle: Text(
        paidLabel(l10n, data.names, me, [
          for (final payer in entry.payers) payer.memberId,
        ]),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: _Amounts(
        base: data.base(expense.baseAmount),
        original: expense.currency == data.group.baseCurrency
            ? null
            : l10n.entryOriginalAmount(
                data.money(expense.amount, expense.currency),
              ),
        detail: (mine, tone),
        pending: entry.pending,
        estimated: expense.rateSource == RateOrigin.estimate.name,
      ),
    );
  }
}

class _PaymentTile extends StatelessWidget {
  const _PaymentTile({
    required this.entry,
    required this.data,
    required this.onTap,
  });

  final PaymentEntry entry;
  final EntryContext data;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.extension<SchplittColors>()!;
    final payment = entry.payment;
    final me = data.group.me;
    final names = data.names;
    final label = payment.fromMemberId == me
        ? l10n.entryPaymentYouTo(names.name(payment.toMemberId))
        : payment.toMemberId == me
        ? l10n.entryPaymentToYou(names.name(payment.fromMemberId))
        : l10n.entryPaymentFromTo(
            names.name(payment.fromMemberId),
            names.name(payment.toMemberId),
          );

    return ListTile(
      minTileHeight: 64,
      onTap: onTap,
      leading: CircleAvatar(
        backgroundColor: colors.accentSoft,
        foregroundColor: colors.accent,
        child: const Icon(Icons.payments_outlined),
      ),
      title: Semantics(
        label: label,
        excludeSemantics: true,
        child: Row(
          children: [
            Flexible(
              child: Text(
                names.who(payment.fromMemberId),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleMedium,
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Icon(Icons.arrow_forward, size: 16, color: colors.muted),
            ),
            Flexible(
              child: Text(
                names.who(payment.toMemberId),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleMedium,
              ),
            ),
          ],
        ),
      ),
      subtitle: Text(
        payment.note ?? l10n.entryPayment,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: _Amounts(
        base: data.base(payment.baseAmount),
        original: payment.currency == data.group.baseCurrency
            ? null
            : l10n.entryOriginalAmount(
                data.money(payment.amount, payment.currency),
              ),
        pending: entry.pending,
        estimated: payment.rateSource == RateOrigin.estimate.name,
      ),
    );
  }
}

class _Amounts extends StatelessWidget {
  const _Amounts({
    required this.base,
    required this.original,
    required this.pending,
    this.estimated = false,
    this.detail,
  });

  final String base;
  final String? original;
  final (String, Color)? detail;
  final bool pending;

  /// The base amount is an estimate until the server sets the rate.
  final bool estimated;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.extension<SchplittColors>()!;
    const tabular = [FontFeature.tabularFigures()];
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (pending) ...[
              Tooltip(
                message: l10n.entryPending,
                child: Icon(
                  Icons.cloud_upload_outlined,
                  size: 16,
                  color: colors.muted,
                  semanticLabel: l10n.entryPending,
                ),
              ),
              const SizedBox(width: 4),
            ],
            if (estimated)
              Tooltip(
                message: l10n.entryEstimatedHint,
                child: Text(
                  l10n.entryEstimated(base),
                  semanticsLabel:
                      '${l10n.entryEstimated(base)}, '
                      '${l10n.entryEstimatedHint}',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontFeatures: tabular,
                  ),
                ),
              )
            else
              Text(
                base,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontFeatures: tabular,
                ),
              ),
          ],
        ),
        if (original case final original?)
          Text(
            original,
            style: theme.textTheme.bodySmall?.copyWith(
              color: colors.muted,
              fontFeatures: tabular,
            ),
          ),
        if (detail case (final text, final tone))
          Text(
            text,
            style: theme.textTheme.bodySmall?.copyWith(
              color: tone,
              fontFeatures: tabular,
            ),
          ),
      ],
    );
  }
}

/// "Alice hat bezahlt", "Du und Bruno habt bezahlt" or "3 Personen haben
/// bezahlt" for the members who paid (ADR 0005).
@visibleForTesting
String paidLabel(
  AppLocalizations l10n,
  MemberNames names,
  String me,
  List<String> payers,
) {
  if (payers.isEmpty) return '';
  if (payers.length > 2) return l10n.entryPaidByCount(payers.length);
  final others = [
    for (final payer in payers)
      if (payer != me) names.name(payer),
  ];
  return switch (others) {
    [] => l10n.entryPaidByYou,
    [final other] when others.length < payers.length => l10n.entryPaidByYouAnd(
      other,
    ),
    [final other] => l10n.entryPaidBy(other),
    [final first, final second, ...] => l10n.entryPaidByTwo(first, second),
  };
}
