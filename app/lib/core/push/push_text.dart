import 'package:flutter/foundation.dart';
import 'package:schplitt/core/format/money.dart';
import 'package:schplitt/core/push/push_platform.dart';
import 'package:schplitt/l10n/app_localizations.dart';

/// What happened to an entry (ADR 0008).
enum PushEvent { created, changed, deleted }

/// What a push message is about (ADR 0008).
@immutable
sealed class PushSubject {
  const PushSubject({required this.groupId});

  final String groupId;

  /// One notification per tag: a later message replaces it.
  String get tag;

  /// The subject of [data], or `null` if the app does not know it.
  static PushSubject? parse(Map<String, String> data) {
    final groupId = data['groupId'];
    if (groupId == null || groupId.isEmpty) return null;
    final type = data['type'];
    final memberId = data['memberId'];
    final memberEvent = switch (type) {
      'member_joined' => MemberEvent.joined,
      'payment_reminder' => MemberEvent.reminder,
      _ => null,
    };
    if (memberEvent != null) {
      if (memberId == null || memberId.isEmpty) return null;
      return MemberSubject(
        event: memberEvent,
        groupId: groupId,
        memberId: memberId,
      );
    }
    final parts = type?.split('_');
    if (parts == null || parts.length != 2) return null;
    final [kind, eventName] = parts;
    final event = PushEvent.values.asNameMap()[eventName];
    final entryId = switch (kind) {
      'expense' => data['expenseId'],
      'payment' => data['paymentId'],
      _ => null,
    };
    if (event == null || entryId == null || entryId.isEmpty) return null;
    return EntrySubject(
      payment: kind == 'payment',
      event: event,
      groupId: groupId,
      entryId: entryId,
    );
  }
}

/// `{"type": "expense_created", "groupId": …, "expenseId": …}`, or a
/// payment with `paymentId`.
class EntrySubject extends PushSubject {
  const EntrySubject({
    required this.payment,
    required this.event,
    required super.groupId,
    required this.entryId,
  });

  final bool payment;
  final PushEvent event;
  final String entryId;

  @override
  String get tag => entryId;
}

/// Someone joined the group, or reminds the user to pay.
enum MemberEvent { joined, reminder }

/// `{"type": "member_joined" | "payment_reminder", "groupId": …,
/// "memberId": …}`: the member who joined, or who asks.
class MemberSubject extends PushSubject {
  const MemberSubject({
    required this.event,
    required super.groupId,
    required this.memberId,
  });

  final MemberEvent event;
  final String memberId;

  @override
  String get tag => '${event.name}:$memberId';
}

/// A member an entry names.
@immutable
class SnapshotMember {
  const SnapshotMember(this.name, {this.removed = false, this.me = false});

  final String name;

  /// Whether they left the group or were removed.
  final bool removed;

  /// Whether it is the signed-in user.
  final bool me;
}

/// An entry as the app stores it, as far as a notification shows it.
@immutable
sealed class EntrySnapshot {
  const EntrySnapshot({
    required this.amount,
    required this.currency,
    required this.decimals,
  });

  final int amount;
  final String currency;
  final int decimals;
}

class ExpenseSnapshot extends EntrySnapshot {
  const ExpenseSnapshot({
    required this.title,
    required this.recordedBy,
    required super.amount,
    required super.currency,
    required super.decimals,
  });

  final String title;

  /// Who recorded it, if known.
  final SnapshotMember? recordedBy;
}

class PaymentSnapshot extends EntrySnapshot {
  const PaymentSnapshot({
    required this.from,
    required this.to,
    required super.amount,
    required super.currency,
    required super.decimals,
  });

  final SnapshotMember? from;
  final SnapshotMember? to;
}

/// What the user pays someone in the settlement, for a reminder.
@immutable
class Debt {
  const Debt({
    required this.to,
    required this.amount,
    required this.currency,
    required this.decimals,
  });

  final SnapshotMember? to;
  final int amount;
  final String currency;
  final int decimals;
}

/// The notification about [subject] in the group [groupName], from the
/// entry as stored [before] and [after] syncing. A deleted entry is shown
/// as it was; without the entry, only what happened.
PushNotification notificationFor(
  EntrySubject subject, {
  required String? groupName,
  required EntrySnapshot? before,
  required EntrySnapshot? after,
  required AppLocalizations l10n,
}) {
  final entry = subject.event == PushEvent.deleted
      ? before ?? after
      : after ?? before;
  return PushNotification(
    tag: subject.tag,
    groupId: subject.groupId,
    title: groupName ?? l10n.appName,
    body: switch (entry) {
      ExpenseSnapshot() when !subject.payment => _expense(
        subject.event,
        entry,
        l10n,
      ),
      PaymentSnapshot() when subject.payment => _payment(
        subject.event,
        entry,
        l10n,
      ),
      _ => _unknown(subject, l10n),
    },
    channelName: l10n.pushChannelName,
    summaryOne: l10n.pushSummaryOne,
    summaryOther: l10n.pushSummaryOther('%d'),
  );
}

String _amount(EntrySnapshot entry, AppLocalizations l10n) =>
    formatMoney(entry.amount, entry.currency, entry.decimals, l10n.localeName);

/// The member's name as the app shows it elsewhere: marked once they
/// left (`MemberNames.name`).
String _name(SnapshotMember? member, AppLocalizations l10n) => switch (member) {
  null => l10n.pushSomeone,
  SnapshotMember(removed: true) => l10n.memberRemoved(member.name),
  _ => member.name,
};

String _expense(PushEvent event, ExpenseSnapshot entry, AppLocalizations l10n) {
  final amount = _amount(entry, l10n);
  return switch (event) {
    PushEvent.created => switch (entry.recordedBy) {
      final by? when !by.me => l10n.pushExpenseCreatedBy(
        _name(by, l10n),
        entry.title,
        amount,
      ),
      _ => l10n.pushExpenseCreated(entry.title, amount),
    },
    PushEvent.changed => l10n.pushExpenseChanged(entry.title, amount),
    PushEvent.deleted => l10n.pushExpenseDeleted(entry.title, amount),
  };
}

String _payment(PushEvent event, PaymentSnapshot entry, AppLocalizations l10n) {
  final amount = _amount(entry, l10n);
  final from = _name(entry.from, l10n);
  final to = _name(entry.to, l10n);
  if (entry.to?.me ?? false) {
    return switch (event) {
      PushEvent.created => l10n.pushPaymentCreatedToYou(from, amount),
      PushEvent.changed => l10n.pushPaymentChangedToYou(from, amount),
      PushEvent.deleted => l10n.pushPaymentDeletedToYou(from, amount),
    };
  }
  if (entry.from?.me ?? false) {
    return switch (event) {
      PushEvent.created => l10n.pushPaymentCreatedFromYou(to, amount),
      PushEvent.changed => l10n.pushPaymentChangedFromYou(to, amount),
      PushEvent.deleted => l10n.pushPaymentDeletedFromYou(to, amount),
    };
  }
  return switch (event) {
    PushEvent.created => l10n.pushPaymentCreated(from, to, amount),
    PushEvent.changed => l10n.pushPaymentChanged(from, to, amount),
    PushEvent.deleted => l10n.pushPaymentDeleted(from, to, amount),
  };
}

String _unknown(EntrySubject subject, AppLocalizations l10n) =>
    switch ((subject.payment, subject.event)) {
      (false, PushEvent.created) => l10n.pushExpenseCreatedUnknown,
      (false, PushEvent.changed) => l10n.pushExpenseChangedUnknown,
      (false, PushEvent.deleted) => l10n.pushExpenseDeletedUnknown,
      (true, PushEvent.created) => l10n.pushPaymentCreatedUnknown,
      (true, PushEvent.changed) => l10n.pushPaymentChangedUnknown,
      (true, PushEvent.deleted) => l10n.pushPaymentDeletedUnknown,
    };

/// The notification that [member] joined the group [groupName], or asks
/// the user to settle up: then [debts] are what the user pays whom in the
/// settlement after syncing. Without them, it only says who asks.
PushNotification memberNotificationFor(
  MemberSubject subject, {
  required String? groupName,
  required SnapshotMember? member,
  required List<Debt> debts,
  required AppLocalizations l10n,
}) {
  final name = _name(member, l10n);
  final payments = [
    for (final debt in debts)
      l10n.pushReminderPayment(
        formatMoney(debt.amount, debt.currency, debt.decimals, l10n.localeName),
        _name(debt.to, l10n),
      ),
  ].join(', ');
  return PushNotification(
    tag: subject.tag,
    groupId: subject.groupId,
    title: groupName ?? l10n.appName,
    body: switch (subject.event) {
      MemberEvent.joined => l10n.pushMemberJoined(name),
      MemberEvent.reminder when debts.isEmpty => l10n.pushReminder(name),
      MemberEvent.reminder => l10n.pushReminderOwes(name, payments),
    },
    channelName: l10n.pushChannelName,
    summaryOne: l10n.pushSummaryOne,
    summaryOther: l10n.pushSummaryOther('%d'),
  );
}
