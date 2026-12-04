import 'dart:async';

import 'package:drift/drift.dart' hide Column;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:schplitt/core/auth/auth_controller.dart';
import 'package:schplitt/core/db/app_database.dart';
import 'package:schplitt/core/push/device_registration.dart';
import 'package:schplitt/core/push/push_platform.dart';
import 'package:schplitt/core/push/push_text.dart';
import 'package:schplitt/core/router.dart';
import 'package:schplitt/core/settings/device_settings.dart';
import 'package:schplitt/core/sync/sync_controller.dart';
import 'package:schplitt/features/balances/domain/balances.dart';
import 'package:schplitt/features/entries/data/entries_repository.dart';
import 'package:schplitt/l10n/app_localizations.dart';

/// Receives pushes and keeps the device registered (ADR 0008). Read once
/// in `main`, before the first frame: the app may run without a window.
final pushControllerProvider = Provider<PushController>((ref) {
  final controller = PushController(ref);
  final registration = ref.read(deviceRegistrationProvider);
  ref
    ..listen(authControllerProvider.select((session) => session != null), (
      _,
      signedIn,
    ) {
      if (signedIn) unawaited(registration.register());
    }, fireImmediately: true)
    // A registration that failed, offline for example, goes again once
    // the server answers.
    ..listen(syncControllerProvider.select((state) => state.syncedAt), (
      _,
      syncedAt,
    ) {
      if (syncedAt != null && !registration.registered) {
        unawaited(registration.register());
      }
    });
  unawaited(controller._start());
  return controller;
});

class PushController implements PushHandler {
  PushController(this._ref);

  /// How long a message waits for the sync before it is shown anyway.
  static const syncBudget = Duration(seconds: 6);

  /// What showing a notification needs before the platform's deadline.
  static const showReserve = Duration(seconds: 2);

  final Ref _ref;

  PushPlatform get _platform => _ref.read(pushPlatformProvider);
  bool get _signedIn => _ref.read(authControllerProvider) != null;

  Future<void> _start() async {
    final opened = await _platform.listen(this);
    if (opened != null) onOpened(opened);
  }

  @override
  Future<void> onToken(PushToken token) =>
      _ref.read(deviceRegistrationProvider).register(token: token);

  @override
  void onUnregistered() => _ref.read(deviceRegistrationProvider).lost();

  @override
  void onOpened(String groupId) {
    if (!_signedIn) return;
    _ref.read(routerProvider).go(Routes.group(groupId));
  }

  @override
  Future<void> onMessage(IncomingPush push) async {
    final subject = PushSubject.parse(push.data);
    if (subject == null || !_signedIn) return;
    final sync = _ref.read(syncControllerProvider.notifier);
    // The app on screen shows the change itself.
    if (push.visible) {
      unawaited(sync.sync());
      return;
    }
    final database = _ref.read(databaseProvider);
    final before = switch (subject) {
      EntrySubject() => await loadSnapshot(database, subject),
      MemberSubject() => null,
    };
    try {
      await sync.sync().timeout(budgetFor(push.deadline, DateTime.now()));
    } on TimeoutException {
      // Shown with what the app has; the sync goes on.
    }
    if (!_signedIn) return;
    // A group this user is not in: a message for whoever used the device
    // before, until the server dropped its registration.
    final groupName = await loadGroupName(database, subject.groupId);
    if (groupName == null) return;
    // The language chosen in the app, else the device's.
    final l10n = lookupAppLocalizations(
      localeOf(_ref.read(deviceSettingsProvider).language ?? push.locale),
    );
    await _platform.show(switch (subject) {
      EntrySubject() => notificationFor(
        subject,
        groupName: groupName,
        before: before,
        after: await loadSnapshot(database, subject),
        l10n: l10n,
      ),
      MemberSubject() => memberNotificationFor(
        subject,
        groupName: groupName,
        member: await loadMember(database, subject.groupId, subject.memberId),
        debts: subject.event == MemberEvent.reminder
            ? await loadDebts(database, subject.groupId)
            : const [],
        l10n: l10n,
      ),
    });
  }
}

/// How long a message may wait for the sync: [PushController.syncBudget],
/// or less, so that it is shown before the platform's [deadline].
@visibleForTesting
Duration budgetFor(DateTime? deadline, DateTime now) {
  if (deadline == null) return PushController.syncBudget;
  final left = deadline.difference(now) - PushController.showReserve;
  if (left.isNegative) return Duration.zero;
  return left < PushController.syncBudget ? left : PushController.syncBudget;
}

/// The app's locale for the device's language [tag], English if the app
/// does not speak it.
@visibleForTesting
Locale localeOf(String tag) {
  final language = tag.split(RegExp('[-_]')).first.toLowerCase();
  final supported = AppLocalizations.supportedLocales.any(
    (locale) => locale.languageCode == language,
  );
  return Locale(supported ? language : 'en');
}

/// The group's name, if the app stores the group.
Future<String?> loadGroupName(AppDatabase database, String groupId) async {
  final query = database.select(database.groups)
    ..where((group) => group.id.equals(groupId));
  return (await query.getSingleOrNull())?.name;
}

/// The entry [subject] names, as the app stores it.
Future<EntrySnapshot?> loadSnapshot(
  AppDatabase database,
  EntrySubject subject,
) async {
  Future<SnapshotMember?> member(String? memberId) async => memberId == null
      ? null
      : await loadMember(database, subject.groupId, memberId);

  Future<int> decimals(String currency) async {
    final query = database.select(database.currencies)
      ..where((row) => row.code.equals(currency));
    return (await query.getSingleOrNull())?.minorUnits ?? 2;
  }

  if (subject.payment) {
    final query = database.select(database.payments)
      ..where(
        (payment) =>
            payment.id.equals(subject.entryId) &
            payment.groupId.equals(subject.groupId),
      );
    final payment = await query.getSingleOrNull();
    if (payment == null) return null;
    return PaymentSnapshot(
      from: await member(payment.fromMemberId),
      to: await member(payment.toMemberId),
      amount: payment.amount,
      currency: payment.currency,
      decimals: await decimals(payment.currency),
    );
  }
  final query = database.select(database.expenses)
    ..where(
      (expense) =>
          expense.id.equals(subject.entryId) &
          expense.groupId.equals(subject.groupId),
    );
  final expense = await query.getSingleOrNull();
  if (expense == null) return null;
  return ExpenseSnapshot(
    title: expense.title,
    recordedBy: await member(expense.createdBy),
    amount: expense.amount,
    currency: expense.currency,
    decimals: await decimals(expense.currency),
  );
}

/// The member as the app stores it, `null` if it does not.
Future<SnapshotMember?> loadMember(
  AppDatabase database,
  String groupId,
  String memberId,
) async {
  final groupQuery = database.select(database.groups)
    ..where((group) => group.id.equals(groupId));
  final me = (await groupQuery.getSingleOrNull())?.me;
  final query = database.select(database.members)
    ..where((member) => member.id.equals(memberId));
  final row = await query.getSingleOrNull();
  if (row == null) return null;
  return SnapshotMember(
    row.displayName,
    removed: row.removed,
    me: row.id == me,
  );
}

/// What the user pays whom in the group's settlement, from the entries
/// on the device (ADR 0008).
Future<List<Debt>> loadDebts(AppDatabase database, String groupId) async {
  final groupQuery = database.select(database.groups)
    ..where((group) => group.id.equals(groupId));
  final group = await groupQuery.getSingleOrNull();
  if (group == null) return const [];
  final currencyQuery = database.select(database.currencies)
    ..where((row) => row.code.equals(group.baseCurrency));
  final decimals = (await currencyQuery.getSingleOrNull())?.minorUnits ?? 2;
  final entries = await EntriesRepository(database).load(groupId);
  return [
    for (final transfer in Balances.of(entries).transfers())
      if (transfer.from == group.me)
        Debt(
          to: await loadMember(database, groupId, transfer.to),
          amount: transfer.amount,
          currency: group.baseCurrency,
          decimals: decimals,
        ),
  ];
}
