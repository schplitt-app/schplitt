import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:schplitt/core/auth/auth_controller.dart';
import 'package:schplitt/core/auth/token_store.dart';
import 'package:schplitt/core/sync/sync_controller.dart';
import 'package:schplitt/core/sync/sync_service.dart';
import 'package:schplitt/core/sync/sync_store.dart';

import '../../helpers/fake_http.dart';
import '../../helpers/fakes.dart';
import '../../helpers/sync_fixtures.dart';

/// Counts syncs, each finishing when [gate] says so.
class FakeSyncService extends SyncService {
  FakeSyncService()
    : super(
        SyncStore(memoryDatabase()),
        fakeApi(FakeHttp((_) => jsonResponse(null))),
      );

  int syncs = 0;
  Completer<void> gate = Completer<void>()..complete();
  Exception? error;
  Error? crash;

  @override
  Future<void> syncAll() async {
    syncs++;
    await gate.future;
    if (error case final error?) throw error;
    if (crash case final crash?) throw crash;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late FakeSyncService service;
  late StreamController<void> network;

  ProviderContainer containerFor({required bool signedIn}) {
    service = FakeSyncService();
    network = StreamController<void>.broadcast();
    addTearDown(network.close);
    final container = ProviderContainer(
      overrides: [
        initialSessionProvider.overrideWithValue(
          signedIn ? sessionExpiringAt(DateTime.utc(2100)) : null,
        ),
        tokenStoreProvider.overrideWithValue(InMemoryTokenStore()),
        syncServiceProvider.overrideWithValue(service),
        connectivityChangesProvider.overrideWithValue(network.stream),
      ],
    );
    addTearDown(container.dispose);
    container.listen(syncControllerProvider, (_, _) {});
    return container;
  }

  Future<void> settle() => Future<void>.delayed(Duration.zero);

  test('syncs at once when signed in', () async {
    final container = containerFor(signedIn: true);
    await settle();

    expect(service.syncs, 1);
    expect(container.read(syncControllerProvider).syncedAt, isNotNull);
  });

  test('does nothing while signed out', () async {
    containerFor(signedIn: false);
    await settle();
    network.add(null);
    await settle();

    expect(service.syncs, 0);
  });

  test('asked while syncing, it syncs once more afterwards', () async {
    final container = containerFor(signedIn: true);
    await settle();
    service.gate = Completer<void>();
    final controller = container.read(syncControllerProvider.notifier);

    final first = controller.sync();
    final second = controller.sync();
    final third = controller.sync();
    expect(container.read(syncControllerProvider).running, isTrue);
    service.gate.complete();
    await Future.wait([first, second, third]);

    // The start, the one asked for, and one more for those asked meanwhile.
    expect(service.syncs, 3);
  });

  test('syncs when the network comes back', () async {
    containerFor(signedIn: true);
    await settle();

    network.add(null);
    await settle();

    expect(service.syncs, 2);
  });

  test('remembers that it is offline', () async {
    final container = containerFor(signedIn: true);
    await settle();
    service.error = DioException.connectionError(
      requestOptions: RequestOptions(),
      reason: 'refused',
    );

    await container.read(syncControllerProvider.notifier).sync();

    final state = container.read(syncControllerProvider);
    expect(state.offline, isTrue);
    expect(state.syncedAt, isNotNull);
  });

  test('a crash does not leave it running', () async {
    final container = containerFor(signedIn: true);
    await settle();
    service.crash = StateError('bug');

    await container.read(syncControllerProvider.notifier).sync();

    final state = container.read(syncControllerProvider);
    expect(state.running, isFalse);
    expect(state.failure, isA<StateError>());
  });
}
