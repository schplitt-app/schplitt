import 'package:schplitt/core/sync/sync_controller.dart';

/// Syncs as [result] says, without a server.
class FakeSyncController extends SyncController {
  FakeSyncController(this.result);

  final Future<void> Function() result;
  int syncs = 0;

  @override
  SyncState build() => const SyncState();

  @override
  Future<void> sync() async {
    syncs++;
    state = const SyncState(running: true);
    try {
      await result();
      state = SyncState(syncedAt: DateTime.utc(2026, 11, 15));
    } on Exception catch (error) {
      state = SyncState(failure: error);
    }
  }
}
