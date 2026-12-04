import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:schplitt/core/api/api_client.dart';
import 'package:schplitt/core/api/api_failure.dart';
import 'package:schplitt/core/auth/auth_controller.dart';
import 'package:schplitt/core/auth/token_store.dart';
import 'package:schplitt/core/settings/server_url.dart';

import '../../helpers/fakes.dart';

void main() {
  test('signing out drops the client and everything built on it', () async {
    final container = ProviderContainer(
      overrides: [
        serverUrlStoreProvider.overrideWithValue(
          InMemoryServerUrlStore(Uri.parse('https://schplitt.example')),
        ),
        tokenStoreProvider.overrideWithValue(InMemoryTokenStore()),
        initialSessionProvider.overrideWithValue(
          sessionExpiringAt(DateTime.utc(2100)),
        ),
      ],
    );
    addTearDown(container.dispose);
    final derived = Provider((ref) => Object.hash(ref.watch(apiProvider), 1));
    final subscription = container.listen(derived, (_, _) {});
    final before = container.read(apiProvider);

    await container.read(authControllerProvider.notifier).forget();

    expect(container.read(apiProvider), isNot(same(before)));
    expect(subscription.read(), isNot(Object.hash(before, 1)));
  });

  test('a refreshed token keeps the client', () {
    final container = ProviderContainer(
      overrides: [
        serverUrlStoreProvider.overrideWithValue(
          InMemoryServerUrlStore(Uri.parse('https://schplitt.example')),
        ),
        initialSessionProvider.overrideWithValue(
          sessionExpiringAt(DateTime.utc(2100)),
        ),
      ],
    );
    addTearDown(container.dispose);
    final before = container.read(apiProvider);

    container.read(authControllerProvider.notifier).state = sessionExpiringAt(
      DateTime.utc(2100),
      token: 'fresh',
    );

    expect(container.read(apiProvider), same(before));
  });

  test('without a server, requests fail as if offline', () async {
    final container = ProviderContainer(
      overrides: [
        serverUrlStoreProvider.overrideWithValue(InMemoryServerUrlStore()),
      ],
    );
    addTearDown(container.dispose);

    final api = container.read(apiProvider);

    await expectLater(
      api.getCurrenciesApi().listCurrencies(),
      throwsA(
        isA<DioException>().having(apiFailureOf, 'failure', ApiFailure.offline),
      ),
    );
  });
}
