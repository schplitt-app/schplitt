import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:schplitt/core/api/api_failure.dart';
import 'package:schplitt/core/format/money.dart';
import 'package:schplitt/core/layout/adaptive_shell.dart';
import 'package:schplitt/core/theme/app_theme.dart';
import 'package:schplitt/core/theme/schplitt_colors.dart';
import 'package:schplitt/features/balances/data/reminders_repository.dart';
import 'package:schplitt/features/balances/domain/balances.dart';
import 'package:schplitt/features/entries/presentation/form_parts.dart';
import 'package:schplitt/features/entries/presentation/labels.dart';
import 'package:schplitt/features/entries/presentation/payment_form.dart';
import 'package:schplitt/features/payee/presentation/payee_options.dart';
import 'package:schplitt/l10n/app_localizations.dart';
import 'package:schplitt_api/schplitt_api.dart';

/// Who owes whom, and the payments that settle it (ADR 0005), from the
/// entries on the device. Reminding people to pay needs a connection
/// (ADR 0008).
class BalancesTab extends ConsumerStatefulWidget {
  const BalancesTab({
    required this.data,
    required this.balances,
    required this.onRefresh,
    super.key,
  });

  final EntryFormData data;
  final Balances balances;
  final Future<void> Function() onRefresh;

  @override
  ConsumerState<BalancesTab> createState() => _BalancesTabState();
}

class _BalancesTabState extends ConsumerState<BalancesTab> {
  /// Whether a reminder is on its way.
  bool _reminding = false;

  /// Rebuilds every minute, so "reminded … ago" and the 24 hours keep up
  /// on a tab left open.
  late final Timer _clock;

  @override
  void initState() {
    super.initState();
    _clock = Timer.periodic(const Duration(minutes: 1), (_) => setState(() {}));
  }

  @override
  void dispose() {
    _clock.cancel();
    super.dispose();
  }

  Future<void> _remind({String? memberId}) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final group = widget.data.group;
    final names = MemberNames(l10n, widget.data.members, me: group.me);
    setState(() => _reminding = true);
    try {
      final sent = await ref
          .read(remindersRepositoryProvider)
          .remind(group.id, memberId: memberId);
      final who = sent.map((r) => names.who(r.memberId)).join(', ');
      messenger.showSnackBar(SnackBar(content: Text(l10n.reminderSent(who))));
    } on Object catch (error) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(switch (problemCodeOf(error)) {
            'reminded_recently' => l10n.errorRemindedRecently,
            'nothing_owed' => l10n.errorNothingOwed,
            'not_remindable' => l10n.errorNotRemindable,
            _ => apiFailureMessage(l10n, error),
          }),
        ),
      );
    } finally {
      // A tab closed meanwhile loads them anew when it shows again.
      if (mounted) {
        ref.invalidate(remindersProvider(group.id));
        setState(() => _reminding = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final BalancesTab(:data, :balances, :onRefresh) = widget;
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.extension<SchplittColors>()!;
    final group = data.group;
    final names = MemberNames(l10n, data.members, me: group.me);
    final locale = Localizations.localeOf(context).toLanguageTag();
    String money(int minor) => formatMoney(
      minor,
      group.baseCurrency,
      decimalsOf(data.minorUnits, group.baseCurrency),
      locale,
    );
    final transfers = sortTransfers(balances.transfers(), group.me);
    final rows = balanceRows(
      balances,
      [for (final m in data.current) m.id],
      [
        for (final m in data.members)
          if (m.removed) m.id,
      ],
    );
    final muted = theme.textTheme.bodyMedium?.copyWith(color: colors.muted);
    // The payment form lists the members the store knows.
    final known = {for (final m in data.members) m.id};
    final byId = {for (final m in data.members) m.id: m};
    bool canRemind(String member) => remindable(byId[member], group.me);
    // Payment details come from the server, for its current members with
    // an account (ADR 0011).
    bool paysAccount(Transfer transfer) {
      final to = byId[transfer.to];
      return transfer.from == group.me &&
          !group.local &&
          to != null &&
          !to.placeholder &&
          !to.removed;
    }

    // Local groups have only placeholders, and no server to ask.
    final reminders = group.local
        ? const AsyncData(<ReminderResponse>[])
        : ref.watch(remindersProvider(group.id));
    final sent = [
      for (final r in reminders.value ?? const <ReminderResponse>[])
        (r.memberId, r.sentAt),
    ];
    final now = DateTime.now();
    final debtors = debtorsToRemind(transfers, canRemind);
    final allReminded = debtors.every(
      (id) => remindedAt(sent, id, now) != null,
    );
    // Reminders that could not be loaded: nobody can be reminded now; say
    // why once. A failed reload keeps the reminders it had.
    final failure = reminders.hasValue || debtors.isEmpty
        ? null
        : reminders.error;
    final canSend = reminders.hasValue && !_reminding;

    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ReadableWidth(
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
          children: [
            Text(l10n.transfersTitle, style: theme.textTheme.titleLarge),
            const SizedBox(height: 4),
            Text(
              transfers.isEmpty ? l10n.transfersNone : l10n.transfersHint,
              style: muted,
            ),
            const SizedBox(height: 12),
            for (final transfer in transfers) ...[
              _TransferCard(
                from: names.who(transfer.from),
                to: names.who(transfer.to),
                amount: money(transfer.amount),
                onRecord:
                    known.contains(transfer.from) && known.contains(transfer.to)
                    ? () => showEntryForm(
                        context,
                        PaymentForm(data: data, suggestion: transfer),
                      )
                    : null,
                reminder:
                    transfer.to == group.me &&
                        canRemind(transfer.from) &&
                        reminders.hasValue
                    ? _Reminder(
                        sentAt: remindedAt(sent, transfer.from, now),
                        now: now,
                        name: names.who(transfer.from),
                        onRemind: canSend
                            ? () => _remind(memberId: transfer.from)
                            : null,
                      )
                    : null,
                payee: paysAccount(transfer)
                    ? PayeeOptions(
                        groupId: group.id,
                        memberId: transfer.to,
                        name: names.who(transfer.to),
                        amount: amountInput(
                          transfer.amount,
                          decimalsOf(data.minorUnits, group.baseCurrency),
                          locale,
                        ),
                        amountText: money(transfer.amount),
                      )
                    : null,
              ),
              const SizedBox(height: 8),
            ],
            if (failure != null)
              Text(
                apiFailureOf(failure) == ApiFailure.offline
                    ? l10n.reminderOffline
                    : apiFailureMessage(l10n, failure),
                style: muted,
              )
            else if (debtors.isNotEmpty && reminders.hasValue) ...[
              if (allReminded)
                Text(l10n.reminderAllReminded, style: muted)
              else ...[
                Align(
                  alignment: Alignment.centerLeft,
                  child: OutlinedButton.icon(
                    onPressed: canSend ? _remind : null,
                    icon: const Icon(Icons.notifications_active_outlined),
                    label: Text(l10n.reminderAskAll),
                  ),
                ),
                const SizedBox(height: 4),
                Text(l10n.reminderAskAllHint, style: muted),
              ],
            ],
            const SizedBox(height: 24),
            Text(l10n.balancesTitle, style: theme.textTheme.titleLarge),
            if (balances.estimated) ...[
              const SizedBox(height: 4),
              Text(l10n.balancesEstimated, style: muted),
            ],
            const SizedBox(height: 8),
            for (final (id, amount) in rows)
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  names.who(id),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                trailing: _BalanceAmount(
                  amount: amount,
                  text: money(amount.abs()),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _BalanceAmount extends StatelessWidget {
  const _BalanceAmount({required this.amount, required this.text});

  final int amount;
  final String text;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.extension<SchplittColors>()!;
    final (label, tone) = switch (amount.sign) {
      1 => (l10n.balanceGets, colors.gets),
      -1 => (l10n.balanceOwes, colors.owes),
      _ => (l10n.balanceSettled, colors.muted),
    };
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        if (amount != 0)
          Text(
            text,
            style: theme.textTheme.titleMedium?.copyWith(
              color: tone,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        Text(label, style: theme.textTheme.bodySmall?.copyWith(color: tone)),
      ],
    );
  }
}

/// Reminding the payer of a transfer to the user.
class _Reminder {
  const _Reminder({
    required this.sentAt,
    required this.now,
    required this.name,
    required this.onRemind,
  });

  /// When the user last reminded them within a day, if they did.
  final DateTime? sentAt;
  final DateTime now;
  final String name;

  /// `null` disables the button.
  final VoidCallback? onRemind;
}

class _TransferCard extends StatelessWidget {
  const _TransferCard({
    required this.from,
    required this.to,
    required this.amount,
    required this.onRecord,
    this.reminder,
    this.payee,
  });

  final String from;
  final String to;
  final String amount;

  /// `null` hides the button.
  final VoidCallback? onRecord;

  /// `null` if the user cannot remind the payer.
  final _Reminder? reminder;

  /// Where the recipient wants to be paid, for a transfer the user makes.
  final Widget? payee;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.extension<SchplittColors>()!;
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 8, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Flexible(
                  child: Text(
                    from,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleMedium,
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Icon(
                    Icons.arrow_forward,
                    size: 18,
                    color: colors.muted,
                  ),
                ),
                Flexible(
                  child: Text(
                    to,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleMedium,
                  ),
                ),
                const Spacer(),
                Text(
                  amount,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                const SizedBox(width: 8),
              ],
            ),
            Wrap(
              alignment: WrapAlignment.end,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              children: [
                if (reminder case final reminder?)
                  if (reminder.sentAt case final sentAt?)
                    Text(
                      _ago(l10n, reminder.now.difference(sentAt)),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colors.muted,
                      ),
                    )
                  else
                    TextButton.icon(
                      onPressed: reminder.onRemind,
                      icon: const Icon(Icons.notifications_active_outlined),
                      label: Semantics(
                        label: l10n.reminderSendLabel(reminder.name, amount),
                        excludeSemantics: true,
                        child: Text(l10n.reminderSend),
                      ),
                    ),
                if (onRecord case final onRecord?)
                  TextButton.icon(
                    onPressed: onRecord,
                    icon: const Icon(Icons.check),
                    label: Semantics(
                      label: l10n.transferRecordLabel(from, to, amount),
                      excludeSemantics: true,
                      child: Text(l10n.transferRecord),
                    ),
                  ),
              ],
            ),
            ?payee,
          ],
        ),
      ),
    );
  }
}

/// "Reminded 3 hours ago": minutes under an hour (at least one), then
/// hours, each rounded down.
String _ago(AppLocalizations l10n, Duration ago) {
  final minutes = ago.inMinutes < 1 ? 1 : ago.inMinutes;
  return minutes < 60
      ? l10n.reminderSentMinutesAgo(minutes)
      : l10n.reminderSentHoursAgo(ago.inHours);
}

/// The user's own balance with a way to the settling up, above the
/// entries.
class MyBalanceCard extends StatelessWidget {
  const MyBalanceCard({
    required this.amount,
    required this.text,
    required this.onSettle,
    super.key,
  });

  final int amount;

  /// The amount without sign, formatted.
  final String text;
  final VoidCallback onSettle;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.extension<SchplittColors>()!;
    final (label, tone) = switch (amount.sign) {
      1 => (l10n.myBalanceGets(text), colors.gets),
      -1 => (l10n.myBalanceOwes(text), colors.owes),
      _ => (l10n.myBalanceSettled, colors.muted),
    };
    return Card(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
        child: Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: weighted(
                  theme.textTheme.titleMedium!,
                  FontWeight.w700,
                ).copyWith(color: tone),
              ),
            ),
            TextButton(onPressed: onSettle, child: Text(l10n.balancesShow)),
          ],
        ),
      ),
    );
  }
}
