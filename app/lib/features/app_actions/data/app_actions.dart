import 'dart:async';

import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:schplitt/core/auth/auth_controller.dart';
import 'package:schplitt/core/db/app_database.dart';
import 'package:schplitt/core/format/dates.dart';
import 'package:schplitt/core/format/money.dart';
import 'package:schplitt/core/sync/sync_controller.dart';
import 'package:schplitt/core/sync/sync_service.dart';
import 'package:schplitt/core/sync/sync_store.dart';
import 'package:schplitt/features/ai_apps/domain/agent_access.dart';
import 'package:schplitt/features/entries/data/entry_writer.dart';
import 'package:schplitt/features/entries/domain/rates.dart';
import 'package:schplitt/features/entries/domain/split.dart';
import 'package:schplitt/features/groups/data/groups_repository.dart';
import 'package:schplitt_api/schplitt_api.dart';

/// Why an app action could not be done; [code] tells the platform which
/// error to report to the assistant.
class AppActionException implements Exception {
  const AppActionException(this.code, this.message);

  /// `not_found`, `ambiguous`, `invalid_argument` or `not_allowed`.
  final String code;

  /// For the assistant, in English; it words the answer itself.
  final String message;

  @override
  String toString() => 'AppActionException($code): $message';
}

/// What system assistants such as Gemini (Android AppFunctions) and Siri
/// (App Intents) may do in the app (ADR 0012): list the groups with the
/// user's balance, and record an expense the user paid for everyone. It
/// works on the offline store like the app's screens (ADR 0007), signed
/// in or with local groups, and the sync takes it to the server.
///
/// Answers are plain maps that cross the platform channel; amounts are
/// decimal strings with a point, such as "42.50".
class AppActions {
  AppActions(
    this._db,
    this._groups,
    this._writer, {
    required this._sync,
    required this._signedIn,
    required this._userAccess,
    this._clock = DateTime.now,
  });

  final AppDatabase _db;
  final GroupsRepository _groups;
  final EntryWriter _writer;
  final void Function() _sync;
  final bool Function() _signedIn;

  /// The user's own level for AI agents, fresh from the server if it can
  /// be had, else as last stored.
  final Future<AgentAccessDto> Function() _userAccess;
  final DateTime Function() _clock;

  /// The groups the assistant may see, with the level that counts in each:
  /// the lower of the user's and the group's (ADR 0012). Servers that
  /// don't know the group's level allow everything.
  Future<List<(GroupRow, AgentAccessDto)>> _visibleGroups() async {
    final user = await _userAccess();
    return [
      for (final group in await _groups.watchAll(onlyLocal: !_signedIn()).first)
        if (agentAccessWithin(
              user,
              agentAccessNamed(group.aiAccess, AgentAccessDto.editAll),
            )
            case final level when agentMayRead(level))
          (group, level),
    ];
  }

  /// Every group with the user's own balance in its base currency.
  Future<List<Map<String, Object?>>> listGroups() async {
    final groups = await _visibleGroups();
    final balances = await _groups.watchMyBalances().first;
    final units = await _groups.watchMinorUnits().first;
    return [
      for (final (group, _) in groups)
        _summary(group, balances[group.id]?.amount ?? 0, units),
    ];
  }

  /// The user's balance in the group named [group], or in their only one.
  Future<Map<String, Object?>> getBalance({String? group}) async {
    final (row, _) = await _find(group);
    final balances = await _groups.watchMyBalances().first;
    final units = await _groups.watchMinorUnits().first;
    return _summary(row, balances[row.id]?.amount ?? 0, units);
  }

  /// Records an expense of [amount] in the group's base currency that the
  /// user paid and everyone in the group shares equally, dated today.
  /// Anything else (other payers, splits or currencies) needs the app.
  Future<Map<String, Object?>> addExpense({
    required String title,
    required String amount,
    String? group,
    String? currency,
    String? note,
  }) async {
    final (row, level) = await _find(group);
    if (!agentMayAdd(level)) {
      throw const AppActionException(
        'not_allowed',
        'AI apps may only read in this group; the user can record this '
            'in Schplitt. The user sets this in the AI apps settings, the '
            "group's owners in its settings.",
      );
    }
    final trimmed = title.trim();
    if (trimmed.isEmpty || trimmed.length > 200) {
      throw const AppActionException(
        'invalid_argument',
        'The title needs 1 to 200 characters.',
      );
    }
    if (currency != null &&
        currency.trim().isNotEmpty &&
        currency.trim().toUpperCase() != row.baseCurrency) {
      throw AppActionException(
        'invalid_argument',
        "Only amounts in ${row.baseCurrency}, the group's currency, can be "
            'added this way; use the app for other currencies.',
      );
    }
    final units = await _groups.watchMinorUnits().first;
    final decimals = decimalsOf(units, row.baseCurrency);
    // Assistants write numbers with a point; "en" reads "1,000.50" too.
    final minor = parseAmount(amount, decimals, 'en');
    if (minor == null) {
      throw AppActionException(
        'invalid_argument',
        'The amount must be a positive number with at most $decimals '
            'decimals, such as "42.50".',
      );
    }
    final members =
        await (_db.select(_db.members)
              ..where((m) => m.groupId.equals(row.id) & m.removed.equals(false))
              ..orderBy([(m) => OrderingTerm.asc(m.id)]))
            .get();
    final split = previewSplit(
      SplitKind.equal,
      minor,
      [for (final member in members) (member: member.id, value: '')],
      decimals,
      'en',
    );
    if (split is! SplitOk) {
      throw const AppActionException(
        'invalid_argument',
        'The group has nobody to share the expense.',
      );
    }
    final id = await _writer.saveExpense(
      row,
      ExpenseDraft(
        title: trimmed,
        categoryId: null,
        spentOn: today(_clock),
        amount: minor,
        currency: row.baseCurrency,
        rate: const RateReady(),
        payers: {row.me: minor},
        method: SplitKind.equal,
        split: split,
        note: note == null || note.trim().isEmpty ? null : note.trim(),
      ),
      minorUnits: units,
    );
    if (!row.local) _sync();
    return {
      'id': id,
      'group': row.name,
      'title': trimmed,
      'amount': decimalText(minor, decimals),
      'currency': row.baseCurrency,
      'sharedBy': members.length,
    };
  }

  Map<String, Object?> _summary(
    GroupRow group,
    int balance,
    Map<String, int> units,
  ) => {
    'id': group.id,
    'name': group.name,
    'currency': group.baseCurrency,
    // Positive: the user gets money back; negative: they owe.
    'balance': decimalText(balance, decimalsOf(units, group.baseCurrency)),
  };

  /// The group by name, ignoring case: an exact match first, else the
  /// only one that contains it; without a name the user's only group.
  Future<(GroupRow, AgentAccessDto)> _find(String? name) async {
    final groups = await _visibleGroups();
    final wanted = name?.trim().toLowerCase() ?? '';
    if (wanted.isEmpty) {
      if (groups.length == 1) return groups.single;
      throw AppActionException(
        groups.isEmpty ? 'not_found' : 'ambiguous',
        groups.isEmpty
            ? 'The user has no groups yet.'
            : 'Name the group: ${_names(groups)}.',
      );
    }
    final exact = [
      for (final group in groups)
        if (group.$1.name.toLowerCase() == wanted) group,
    ];
    if (exact.length == 1) return exact.single;
    final partial = exact.isNotEmpty
        ? exact
        : [
            for (final group in groups)
              if (group.$1.name.toLowerCase().contains(wanted)) group,
          ];
    if (partial.length == 1) return partial.single;
    throw AppActionException(
      partial.isEmpty ? 'not_found' : 'ambiguous',
      partial.isEmpty
          ? 'No group is called "$name". The groups: ${_names(groups)}.'
          : 'Several groups fit "$name": ${_names(partial)}.',
    );
  }

  static String _names(List<(GroupRow, AgentAccessDto)> groups) =>
      groups.map((group) => group.$1.name).join(', ');
}

final appActionsProvider = Provider<AppActions>(
  (ref) => AppActions(
    ref.watch(databaseProvider),
    ref.watch(groupsRepositoryProvider),
    ref.watch(entryWriterProvider),
    sync: () => unawaited(ref.read(syncControllerProvider.notifier).sync()),
    signedIn: () => ref.read(authControllerProvider) != null,
    userAccess: () async {
      if (ref.read(authControllerProvider) != null) {
        final fresh = await ref
            .read(syncServiceProvider)
            .refreshAgentAccess()
            .timeout(const Duration(seconds: 3), onTimeout: () => null);
        if (fresh != null) return fresh;
      }
      final stored = await ref.read(syncStoreProvider).agentAccess();
      return agentAccessNamed(stored, AgentAccessDto.editOwn);
    },
    clock: ref.read(clockProvider),
  ),
);
