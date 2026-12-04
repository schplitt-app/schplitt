import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:schplitt/core/push/push_text.dart';
import 'package:schplitt/l10n/app_localizations.dart';

void main() {
  final de = lookupAppLocalizations(const Locale('de'));
  final en = lookupAppLocalizations(const Locale('en'));

  const pizza = ExpenseSnapshot(
    title: 'Pizza',
    recordedBy: SnapshotMember('Bruno'),
    amount: 4250,
    currency: 'EUR',
    decimals: 2,
  );
  const payment = PaymentSnapshot(
    from: SnapshotMember('Bruno'),
    to: SnapshotMember('Alice'),
    amount: 1500,
    currency: 'EUR',
    decimals: 2,
  );

  EntrySubject subject(String type, {String id = 'e1'}) =>
      PushSubject.parse({
            'type': type,
            'groupId': 'g1',
            if (type.startsWith('payment'))
              'paymentId': id
            else
              'expenseId': id,
          })!
          as EntrySubject;

  MemberSubject member(String type, {String id = 'm1'}) =>
      PushSubject.parse({'type': type, 'groupId': 'g1', 'memberId': id})!
          as MemberSubject;

  group('parse', () {
    test('reads expenses and payments', () {
      final expense = subject('expense_changed');
      expect(expense.payment, isFalse);
      expect(expense.event, PushEvent.changed);
      expect(expense.groupId, 'g1');
      expect(expense.entryId, 'e1');

      final paid = subject('payment_deleted', id: 'p1');
      expect(paid.payment, isTrue);
      expect(paid.event, PushEvent.deleted);
      expect(paid.entryId, 'p1');
      expect(paid.tag, 'p1');
    });

    test('reads joins and reminders', () {
      final joined = member('member_joined');
      expect(joined.event, MemberEvent.joined);
      expect(joined.groupId, 'g1');
      expect(joined.memberId, 'm1');
      final reminder = member('payment_reminder', id: 'm2');
      expect(reminder.event, MemberEvent.reminder);
      expect(reminder.tag, 'reminder:m2');
      expect(joined.tag, isNot(reminder.tag));
    });

    test('ignores what the app does not know', () {
      for (final data in [
        <String, String>{},
        {'type': 'expense_created', 'groupId': 'g1'},
        {'type': 'expense_created', 'expenseId': 'e1'},
        {'type': 'expense_moved', 'groupId': 'g1', 'expenseId': 'e1'},
        {'type': 'receipt_created', 'groupId': 'g1', 'receiptId': 'r1'},
        {'type': 'payment_created', 'groupId': 'g1', 'expenseId': 'e1'},
        {'type': 'payment_created', 'groupId': 'g1', 'paymentId': ''},
        {'type': 'expense_created', 'groupId': '', 'expenseId': 'e1'},
        {'type': 'expense_created_twice', 'groupId': 'g1', 'expenseId': 'e1'},
        {'type': 'member_joined', 'groupId': 'g1'},
        {'type': 'payment_reminder', 'groupId': 'g1', 'memberId': ''},
        {'type': 'member_joined', 'memberId': 'm1'},
      ]) {
        expect(PushSubject.parse(data), isNull, reason: '$data');
      }
    });
  });

  group('notificationFor', () {
    test('names who recorded a new expense', () {
      final note = notificationFor(
        subject('expense_created'),
        groupName: 'Rom 2027',
        before: null,
        after: pizza,
        l10n: de,
      );
      expect(note.title, 'Rom 2027');
      expect(note.body, 'Bruno hat „Pizza“ eingetragen: 42,50 €');
      expect(note.tag, 'e1');
      expect(note.groupId, 'g1');
      expect(note.channelName, 'Gruppenaktivität');
    });

    test('speaks the device language', () {
      final note = notificationFor(
        subject('expense_created'),
        groupName: 'Rome',
        before: null,
        after: pizza,
        l10n: en,
      );
      expect(note.body, 'Bruno added “Pizza”: €42.50');
      expect(note.channelName, 'Group activity');
    });

    test('a new expense without its recorder', () {
      const anonymous = ExpenseSnapshot(
        title: 'Pizza',
        recordedBy: null,
        amount: 4250,
        currency: 'EUR',
        decimals: 2,
      );
      final note = notificationFor(
        subject('expense_created'),
        groupName: 'Rome',
        before: null,
        after: anonymous,
        l10n: en,
      );
      expect(note.body, 'New expense “Pizza”: €42.50');
    });

    test('shows a change as it is now', () {
      const before = ExpenseSnapshot(
        title: 'Pizza',
        recordedBy: SnapshotMember('Bruno'),
        amount: 1000,
        currency: 'EUR',
        decimals: 2,
      );
      final note = notificationFor(
        subject('expense_changed'),
        groupName: 'Rome',
        before: before,
        after: pizza,
        l10n: en,
      );
      expect(note.body, 'Expense “Pizza” changed: €42.50');
    });

    test('shows a deleted expense as it was', () {
      final note = notificationFor(
        subject('expense_deleted'),
        groupName: 'Rome',
        before: pizza,
        after: null,
        l10n: en,
      );
      expect(note.body, 'Expense “Pizza” deleted: €42.50');
    });

    test('names both sides of a payment', () {
      final created = notificationFor(
        subject('payment_created', id: 'p1'),
        groupName: 'Rome',
        before: null,
        after: payment,
        l10n: de,
      );
      expect(created.body, 'Neue Zahlung von Bruno an Alice: 15,00 €');
      expect(created.tag, 'p1');

      final changed = notificationFor(
        subject('payment_changed', id: 'p1'),
        groupName: 'Rome',
        before: null,
        after: const PaymentSnapshot(
          from: null,
          to: SnapshotMember('Alice'),
          amount: 1500,
          currency: 'EUR',
          decimals: 2,
        ),
        l10n: en,
      );
      expect(changed.body, 'Payment from Someone to Alice changed: €15.00');
    });

    test('addresses the user in payments', () {
      String body(String type, PaymentSnapshot entry) => notificationFor(
        subject(type, id: 'p1'),
        groupName: 'Rome',
        before: entry,
        after: entry,
        l10n: de,
      ).body;
      const toMe = PaymentSnapshot(
        from: SnapshotMember('Bruno'),
        to: SnapshotMember('Alice', me: true),
        amount: 1500,
        currency: 'EUR',
        decimals: 2,
      );
      const fromMe = PaymentSnapshot(
        from: SnapshotMember('Alice', me: true),
        to: SnapshotMember('Bruno'),
        amount: 1500,
        currency: 'EUR',
        decimals: 2,
      );

      expect(
        body('payment_created', toMe),
        'Neue Zahlung von Bruno an dich: 15,00\u00a0€',
      );
      expect(
        body('payment_deleted', toMe),
        'Zahlung von Bruno an dich gelöscht: 15,00\u00a0€',
      );
      expect(
        body('payment_changed', fromMe),
        'Zahlung von dir an Bruno geändert: 15,00\u00a0€',
      );
    });

    test('marks members who left', () {
      const entry = ExpenseSnapshot(
        title: 'Pizza',
        recordedBy: SnapshotMember('Bruno', removed: true),
        amount: 4250,
        currency: 'EUR',
        decimals: 2,
      );
      final note = notificationFor(
        subject('expense_created'),
        groupName: 'Rome',
        before: null,
        after: entry,
        l10n: en,
      );
      expect(note.body, startsWith(en.memberRemoved('Bruno')));
    });

    test('says only what happened without the entry', () {
      final expected = {
        'expense_created': 'New expense',
        'expense_changed': 'An expense was changed',
        'expense_deleted': 'An expense was deleted',
        'payment_created': 'New payment',
        'payment_changed': 'A payment was changed',
        'payment_deleted': 'A payment was deleted',
      };
      for (final MapEntry(key: type, value: body) in expected.entries) {
        final note = notificationFor(
          subject(type),
          groupName: null,
          before: null,
          after: null,
          l10n: en,
        );
        expect(note.body, body, reason: type);
        expect(note.title, 'Schplitt', reason: type);
      }
    });

    test('never shows an entry of the other kind', () {
      final note = notificationFor(
        subject('payment_created', id: 'p1'),
        groupName: 'Rome',
        before: null,
        after: pizza,
        l10n: en,
      );
      expect(note.body, 'New payment');
    });
  });

  group('members', () {
    const bruno = SnapshotMember('Bruno');

    test('says who joined', () {
      final note = memberNotificationFor(
        member('member_joined'),
        groupName: 'Rom 2027',
        member: bruno,
        debts: const [],
        l10n: de,
      );
      expect(note.title, 'Rom 2027');
      expect(note.body, 'Bruno ist der Gruppe beigetreten');
      expect(note.tag, 'joined:m1');
      expect(note.groupId, 'g1');
    });

    test('a reminder says what the user pays whom', () {
      final note = memberNotificationFor(
        member('payment_reminder'),
        groupName: 'Rome',
        member: bruno,
        debts: const [
          Debt(to: bruno, amount: 1200, currency: 'EUR', decimals: 2),
          Debt(
            to: SnapshotMember('Carla', removed: true),
            amount: 500,
            currency: 'EUR',
            decimals: 2,
          ),
        ],
        l10n: en,
      );
      expect(
        note.body,
        'Bruno asks you to settle up: €12.00 to Bruno, €5.00 to Carla (left)',
      );
    });

    test('without debts or names it says less', () {
      final note = memberNotificationFor(
        member('payment_reminder'),
        groupName: null,
        member: null,
        debts: const [],
        l10n: de,
      );
      expect(note.title, 'Schplitt');
      expect(note.body, 'Jemand bittet dich um Ausgleich');
    });
  });
}
