import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:schplitt/core/api/api_failure.dart';
import 'package:schplitt/core/auth/auth_controller.dart';
import 'package:schplitt/core/sync/sync_service.dart';
import 'package:schplitt/core/sync/sync_store.dart';

/// Where syncing stands.
@immutable
class SyncState {
  const SyncState({this.running = false, this.syncedAt, this.failure});

  final bool running;

  /// When the last sync went through, in this run of the app.
  final DateTime? syncedAt;

  /// What went wrong the last time, if it did.
  final Object? failure;

  /// Whether the last sync failed for want of a connection.
  bool get offline =>
      failure != null && apiFailureOf(failure!) == ApiFailure.offline;
}

/// Tells when the network comes back; tests replace it.
final connectivityChangesProvider = Provider<Stream<void>>((ref) {
  return Connectivity().onConnectivityChanged
      .where((results) => !results.contains(ConnectivityResult.none))
      .map((_) {});
});

/// Syncs while someone is signed in: at once, when the app comes back to
/// the foreground, when the network returns, and when asked to.
final syncControllerProvider = NotifierProvider<SyncController, SyncState>(
  SyncController.new,
);

class SyncController extends Notifier<SyncState> {
  Future<void>? _running;
  bool _again = false;

  @override
  SyncState build() {
    final signedIn = ref.watch(
      authControllerProvider.select((session) => session != null),
    );
    if (!signedIn) return const SyncState();

    final lifecycle = AppLifecycleListener(onResume: () => unawaited(sync()));
    final connectivity = ref
        .watch(connectivityChangesProvider)
        .listen((_) => unawaited(sync()));
    ref.onDispose(() {
      lifecycle.dispose();
      unawaited(connectivity.cancel());
    });
    // After build has returned, so the state can change.
    unawaited(Future.microtask(sync));
    return const SyncState();
  }

  /// Syncs now. Asked while a sync runs, it runs once more afterwards, so
  /// changes made meanwhile go out too.
  Future<void> sync() {
    if (_running case final running?) {
      _again = true;
      return running;
    }
    return _running = _loop().whenComplete(() => _running = null);
  }

  bool get _signedIn => ref.read(authControllerProvider) != null;

  Future<void> _loop() async {
    do {
      _again = false;
      // Signed out meanwhile: the store was emptied, nothing to sync.
      if (!ref.mounted || !_signedIn) return;
      final service = ref.read(syncServiceProvider);
      state = SyncState(running: true, syncedAt: state.syncedAt);
      try {
        await service.syncAll();
        if (!ref.mounted) return;
        state = SyncState(syncedAt: ref.read(clockProvider)());
      } on StaleSyncException {
        if (!ref.mounted) return;
        // The store was emptied under this run; whoever is signed in now
        // gets a run of their own if one was asked for.
        state = const SyncState();
        continue;
      } on Object catch (error) {
        // Errors too, so the indicator never keeps spinning.
        if (!ref.mounted) return;
        state = SyncState(syncedAt: state.syncedAt, failure: error);
      }
    } while (_again);
  }
}
