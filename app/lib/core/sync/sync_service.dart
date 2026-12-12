import 'dart:convert';

import 'package:built_value/serializer.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:schplitt/core/api/api_client.dart';
import 'package:schplitt/core/api/api_failure.dart';
import 'package:schplitt/core/sync/receipt_files.dart';
import 'package:schplitt/core/sync/receipt_uploader.dart';
import 'package:schplitt/core/sync/sync_store.dart';
import 'package:schplitt_api/schplitt_api.dart';

/// Pushes the outbox, uploads receipts and pulls the user's groups
/// (ADR 0007, ADR 0006).
class SyncService {
  SyncService(this._store, this._api, {this._uploader});

  /// The most mutations one push takes.
  static const pushLimit = 100;

  final SyncStore _store;
  final SchplittApi _api;
  final ReceiptUploader? _uploader;

  /// The end of the last operation started; the next waits for it, so a
  /// push or pull for a change made in the app never runs alongside a
  /// sync and sends the same batch or applies an older pull last.
  Future<void> _last = Future.value();

  Future<T> _serialized<T>(Future<T> Function() operation) {
    final result = _last.then((_) => operation());
    _last = result.then<void>((_) {}, onError: (Object _) {});
    return result;
  }

  /// Runs [operation] between syncs, never alongside one: e.g. uploading
  /// a local group, which a sync that listed the groups before would
  /// otherwise drop (ADR 0007).
  Future<T> exclusive<T>(Future<T> Function() operation) =>
      _serialized(operation);

  /// Pushes, then brings every group up to date. Throws the first error
  /// after trying all groups; a lost connection ends it at once, and so
  /// does emptying the store ([StaleSyncException]).
  Future<void> syncAll() => _serialized(_syncAll);

  Future<void> _syncAll() async {
    final store = _store.forSync();
    await _push(store);
    // After the push, so the server knows the receipts' expenses.
    await _uploader?.uploadAll(store);
    final currencies = await _api.getCurrenciesApi().listCurrencies();
    await store.replaceCurrencies(currencies.requireData);
    try {
      final limits = await _api.getReceiptsApi().getReceiptLimits();
      await store.replaceReceiptLimits(limits.requireData);
    } on DioException catch (error) {
      // Servers before 0.1.0-rc.10 have no limits to ask; the app keeps
      // the defaults, and the stored ones if anything else goes wrong.
      final kind = apiFailureOf(error);
      if (kind == ApiFailure.offline || kind == ApiFailure.signedOut) rethrow;
    }
    await refreshAgentAccess(store);
    final groups = await _api.getGroupsApi().listGroups();
    final ids = {for (final group in groups.requireData) group.id};
    await store.keepOnly(ids);
    // A local group whose upload was cut short after the server made it
    // (ADR 0007): pulling it would overwrite what is only here.
    ids.removeAll(await store.localGroupIds());

    Object? failure;
    StackTrace? failureTrace;
    for (final id in ids) {
      try {
        await _pull(store, id);
      } on StaleSyncException {
        rethrow;
      } on Exception catch (error, trace) {
        final kind = apiFailureOf(error);
        if (kind == ApiFailure.offline || kind == ApiFailure.signedOut) {
          rethrow;
        }
        failure ??= error;
        failureTrace ??= trace;
      }
    }
    if (failure != null) Error.throwWithStackTrace(failure, failureTrace!);
  }

  /// Stores the user's own level for AI agents (ADR 0012) and returns it;
  /// `null` from servers before it (0.1.0-rc.11), and when it cannot be
  /// read, unless the connection is gone.
  Future<AgentAccessDto?> refreshAgentAccess([SyncStore? store]) async {
    try {
      final settings = await _api.getAiApi().getAgentSettings();
      final access = settings.requireData.access;
      await (store ?? _store).replaceAgentAccess(access);
      return access;
    } on DioException catch (error) {
      final kind = apiFailureOf(error);
      if (store != null &&
          (kind == ApiFailure.offline || kind == ApiFailure.signedOut)) {
        rethrow;
      }
      return null;
    }
  }

  /// Sends the outbox in batches, oldest first, until it is empty. Stops
  /// at the first batch the server could not take, keeping it for the
  /// next try.
  Future<void> push() => _serialized(() => _push(_store.forSync()));

  Future<void> _push(SyncStore store) async {
    var limit = pushLimit;
    while (true) {
      final batch = await store.nextBatch(limit);
      if (batch.isEmpty) return;
      final Map<String, PushOutcome> outcomes;
      try {
        final response = await _api.dio.post<Object>(
          '/api/v1/sync/push',
          data: {
            'mutations': [for (final row in batch) jsonDecode(row.body)],
          },
        );
        outcomes = _outcomes(response.data);
      } on DioException catch (error) {
        // The push was refused as a whole (`invalid_mutation` and the
        // like). Sent one by one, only the culprit is refused; sending it
        // again would not help, so the user sees it.
        if (error.response?.statusCode case final status?
            when status == 400 || status == 422) {
          if (batch.length > 1) {
            limit = 1;
            continue;
          }
          await store.settle(batch, {
            batch.single.mutationId: Refused(
              status: status,
              code: problemCodeOf(error),
            ),
          });
          continue;
        }
        rethrow;
      }
      await store.settle(batch, outcomes);
      // Nothing settled: the server answered for other mutations. Try
      // again with the next sync rather than looping.
      if (!batch.any((row) => outcomes.containsKey(row.mutationId))) return;
    }
  }

  /// Reads the push's results; throws [FormatException] for anything
  /// else, such as a login page of a captive portal.
  Map<String, PushOutcome> _outcomes(Object? data) {
    final PushResponse response;
    try {
      response =
          standardSerializers.deserialize(
                data,
                specifiedType: const FullType(PushResponse),
              )!
              as PushResponse;
    } on Object {
      throw const FormatException('not the results of a push');
    }
    return {
      for (final result in response.results)
        result.id: switch (result.outcome) {
          MutationOutcome.applied => const Applied(),
          _ => Refused(
            status: result.problem?.status ?? 0,
            code: result.problem?.code,
          ),
        },
    };
  }

  /// Brings [groupId] up to date, or drops it if the user is no longer
  /// a member.
  Future<void> pullGroup(String groupId) =>
      _serialized(() => _pull(_store.forSync(), groupId));

  Future<void> _pull(SyncStore store, String groupId) async {
    if (await store.isLocal(groupId)) return;
    final since = await store.cursorOf(groupId);
    final PullResponse pull;
    try {
      pull = since == null
          ? await _completePull(groupId)
          : (await _api.getSyncApi().pullChanges(
              group: groupId,
              since: since,
            )).requireData;
    } on DioException catch (error) {
      switch ((error.response?.statusCode, problemCodeOf(error))) {
        case (404, _):
          await store.dropGroup(groupId);
          return;
        case (422, 'invalid_cursor') when since != null:
          await store.applyPull(await _completePull(groupId));
          return;
        default:
          rethrow;
      }
    }
    await store.applyPull(pull);
  }

  /// Pages of a complete pull (ADR 0007), at most this many expenses,
  /// payments and receipts each.
  static const pageSize = 500;

  /// Every expense and payment of [groupId], fetched in pages and put
  /// together, so the store replaces what it has only once all arrived.
  /// Each page brings the group and its categories; the last page's are
  /// kept, with the cursor that is the same on every page. Servers before
  /// 0.1.0-rc.10 answer 400 to `limit`: then it comes whole.
  Future<PullResponse> _completePull(String groupId) async {
    final api = _api.getSyncApi();
    PullResponse page;
    try {
      page = (await api.pullChanges(
        group: groupId,
        limit: pageSize,
      )).requireData;
    } on DioException catch (error) {
      if (error.response?.statusCode != 400) rethrow;
      return (await api.pullChanges(group: groupId)).requireData;
    }
    final expenses = page.expenses.toBuilder();
    final payments = page.payments.toBuilder();
    final receipts = page.receipts.toBuilder();
    for (var next = page.nextPage; next != null; next = page.nextPage) {
      page = (await api.pullChanges(
        group: groupId,
        limit: pageSize,
        page: next,
      )).requireData;
      expenses.addAll(page.expenses);
      payments.addAll(page.payments);
      receipts.addAll(page.receipts);
    }
    return page.rebuild(
      (b) => b
        ..expenses = expenses
        ..payments = payments
        ..receipts = receipts,
    );
  }
}

final syncServiceProvider = Provider<SyncService>((ref) {
  final api = ref.watch(apiProvider);
  return SyncService(
    ref.watch(syncStoreProvider),
    api,
    uploader: ReceiptUploader(api, ref.watch(receiptFilesProvider)),
  );
});
