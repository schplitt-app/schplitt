// Who owes whom in a group, and the transfers that settle it (ADR 0005),
// computed on the device from the stored entries, so they work offline
// and include changes not sent yet.

import 'package:flutter/foundation.dart';
import 'package:schplitt/core/db/app_database.dart';
import 'package:schplitt/features/entries/data/entries_repository.dart';
import 'package:schplitt/features/entries/domain/rates.dart';

/// A suggested payment that settles part of the balances.
@immutable
class Transfer {
  const Transfer({required this.from, required this.to, required this.amount});

  final String from;
  final String to;

  /// Minor units of the base currency.
  final int amount;

  @override
  bool operator ==(Object other) =>
      other is Transfer &&
      other.from == from &&
      other.to == to &&
      other.amount == amount;

  @override
  int get hashCode => Object.hash(from, to, amount);

  @override
  String toString() => 'Transfer($from → $to: $amount)';
}

/// Net balances per member in minor units of the base currency: positive
/// gets money, negative owes. Members at zero are left out. Not changed
/// after it is made; the transfers are worked out once, when asked.
class Balances {
  Balances._(this.net, this._acquainted, {required this.estimated});

  /// Adds up the base amounts as the server does: an expense credits each
  /// payer with what they paid and debits each participant their share; a
  /// payment credits who sent it and debits who received it.
  factory Balances.of(Iterable<Entry> entries) {
    final net = <String, int>{};
    void add(String member, int delta) =>
        net[member] = (net[member] ?? 0) + delta;
    final acquainted = <String>{};
    void meet(Iterable<String> members) {
      for (final a in members) {
        for (final b in members) {
          if (a != b) acquainted.add(_pair(a, b));
        }
      }
    }

    var estimated = false;
    for (final entry in entries) {
      switch (entry) {
        case ExpenseEntry(:final expense, :final payers, :final shares):
          for (final payer in payers) {
            add(payer.memberId, payer.baseAmount);
          }
          for (final share in shares) {
            add(share.memberId, -share.baseAmount);
          }
          meet({
            for (final payer in payers) payer.memberId,
            for (final share in shares) share.memberId,
          });
          estimated |= expense.rateSource == RateOrigin.estimate.name;
        case PaymentEntry(:final payment):
          add(payment.fromMemberId, payment.baseAmount);
          add(payment.toMemberId, -payment.baseAmount);
          meet([payment.fromMemberId, payment.toMemberId]);
          estimated |= payment.rateSource == RateOrigin.estimate.name;
      }
    }
    net.removeWhere((_, balance) => balance == 0);
    return Balances._(
      Map.unmodifiable(net),
      Set.unmodifiable(acquainted),
      estimated: estimated,
    );
  }

  static String _pair(String a, String b) =>
      a.compareTo(b) < 0 ? '$a $b' : '$b $a';

  /// Pairs of members who were together in an expense or a payment.
  final Set<String> _acquainted;

  /// Whether [a] and [b] were together in an expense or a payment.
  bool knows(String a, String b) => _acquainted.contains(_pair(a, b));

  final Map<String, int> net;

  /// Whether amounts estimated offline count in (ADR 0005).
  final bool estimated;

  int of(String member) => net[member] ?? 0;

  /// As on the server (ADR 0003): one transfer at a time, each settling
  /// its debtor or its creditor, so at most one transfer fewer than
  /// members with a balance. Among the debtors who know an open creditor,
  /// the one who knows the fewest goes first, then the larger debt, then
  /// the lower member ID; they pay the largest creditor they know. When no
  /// debtor knows an open creditor, the largest debtor pays the largest
  /// creditor. Ties between creditors go to the lower member ID.
  List<Transfer> transfers() => _transfers;

  late final List<Transfer> _transfers = List.unmodifiable(_settle());

  List<Transfer> _settle() {
    final creditors = {
      for (final e in net.entries)
        if (e.value > 0) e.key: e.value,
    };
    final debtors = {
      for (final e in net.entries)
        if (e.value < 0) e.key: -e.value,
    };
    // The member with the largest amount among those [accepts] takes,
    // ties to the lower member ID.
    String? largest(Map<String, int> open, bool Function(String) accepts) {
      String? best;
      for (final MapEntry(:key, :value) in open.entries) {
        if (!accepts(key)) continue;
        final bestAmount = best == null ? -1 : open[best]!;
        if (value > bestAmount ||
            (value == bestAmount && key.compareTo(best!) < 0)) {
          best = key;
        }
      }
      return best;
    }

    // How many open creditors each open debtor knows, kept up to date as
    // creditors are settled, as on the server.
    final options = {
      for (final debtor in debtors.keys)
        debtor: creditors.keys.where((c) => knows(debtor, c)).length,
    };

    final transfers = <Transfer>[];
    while (creditors.isNotEmpty && debtors.isNotEmpty) {
      // The debtor with the fewest creditors they know, if any.
      String? debtor;
      var fewest = 0;
      for (final MapEntry(key: candidate, value: debt) in debtors.entries) {
        final known = options[candidate]!;
        if (known == 0) continue;
        final better =
            debtor == null ||
            known < fewest ||
            (known == fewest &&
                (debt > debtors[debtor]! ||
                    (debt == debtors[debtor]! &&
                        candidate.compareTo(debtor) < 0)));
        if (better) {
          debtor = candidate;
          fewest = known;
        }
      }
      final String creditor;
      if (debtor != null) {
        final known = debtor;
        creditor = largest(creditors, (c) => knows(known, c))!;
      } else {
        debtor = largest(debtors, (_) => true)!;
        creditor = largest(creditors, (_) => true)!;
      }

      final amount = creditors[creditor]! < debtors[debtor]!
          ? creditors[creditor]!
          : debtors[debtor]!;
      for (final (open, member) in [(creditors, creditor), (debtors, debtor)]) {
        final left = open[member]! - amount;
        if (left == 0) {
          open.remove(member);
        } else {
          open[member] = left;
        }
      }
      if (!debtors.containsKey(debtor)) options.remove(debtor);
      if (!creditors.containsKey(creditor)) {
        for (final other in options.keys) {
          if (knows(other, creditor)) options[other] = options[other]! - 1;
        }
      }
      transfers.add(Transfer(from: debtor, to: creditor, amount: amount));
    }
    return transfers;
  }
}

/// [current] members (in their order) with their balance, zero included,
/// then [removed] members who still have one; those who get the most
/// first, the given order otherwise.
List<(String, int)> balanceRows(
  Balances balances,
  List<String> current,
  List<String> removed,
) {
  final ids = [
    ...current,
    for (final id in removed)
      if (balances.of(id) != 0) id,
    // Members the store does not list (yet) but who have a balance.
    for (final id in balances.net.keys)
      if (!current.contains(id) && !removed.contains(id)) id,
  ];
  final rows =
      [for (final (order, id) in ids.indexed) (id, balances.of(id), order)]
        ..sort((a, b) {
          final byAmount = b.$2.compareTo(a.$2);
          return byAmount != 0 ? byAmount : a.$3.compareTo(b.$3);
        });
  return [for (final (id, amount, _) in rows) (id, amount)];
}

/// The transfers [me] takes part in first, the others after them.
List<Transfer> sortTransfers(List<Transfer> transfers, String me) {
  bool mine(Transfer t) => t.from == me || t.to == me;
  return [...transfers.where(mine), ...transfers.where((t) => !mine(t))];
}

/// How long a member waits before reminding the same person again
/// (ADR 0008).
const reminderInterval = Duration(hours: 24);

/// Whether the user [me] can remind [member]: a current member with an
/// account.
bool remindable(MemberRow? member, String me) =>
    member != null && member.id != me && !member.placeholder && !member.removed;

/// Everyone asking everyone would remind, each once, in order.
List<String> debtorsToRemind(
  List<Transfer> transfers,
  bool Function(String member) remindable,
) => [
  ...{
    for (final transfer in transfers)
      if (remindable(transfer.from)) transfer.from,
  },
];

/// When the user last reminded [member] within [reminderInterval] before
/// [now], from their reminders as (member, sent at).
DateTime? remindedAt(
  Iterable<(String, DateTime)> reminders,
  String member,
  DateTime now,
) {
  DateTime? latest;
  for (final (id, sentAt) in reminders) {
    if (id != member || now.difference(sentAt) >= reminderInterval) continue;
    if (latest == null || sentAt.isAfter(latest)) latest = sentAt;
  }
  return latest;
}
