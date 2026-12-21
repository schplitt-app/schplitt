import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:schplitt/core/auth/auth_config_client.dart';
import 'package:schplitt/core/auth/auth_controller.dart';
import 'package:schplitt/core/auth/auth_session.dart';
import 'package:schplitt/core/auth/authenticator.dart';
import 'package:schplitt/core/auth/token_audience.dart';
import 'package:schplitt/core/auth/token_store.dart';
import 'package:schplitt/core/db/app_database.dart';
import 'package:schplitt/core/settings/server_url.dart';
import 'package:schplitt/core/sync/mutation.dart';
import 'package:schplitt/core/sync/receipt_files.dart';
import 'package:schplitt/core/sync/sync_store.dart';
import 'package:schplitt/features/groups/data/local_groups.dart';

import '../../helpers/fake_http.dart';
import '../../helpers/fakes.dart';
import '../../helpers/sync_fixtures.dart';

void main() {
  final now = DateTime.utc(2026, 11, 15, 12);
  late FakeAuthenticator authenticator;
  late InMemoryTokenStore store;
  late AppDatabase db;
  late Directory files;

  ProviderContainer containerWith(AuthSession? session) {
    files = Directory.systemTemp.createTempSync('receipts');
    addTearDown(() {
      if (files.existsSync()) files.deleteSync(recursive: true);
    });
    authenticator = FakeAuthenticator();
    store = InMemoryTokenStore(session);
    db = memoryDatabase();
    addTearDown(db.close);
    final container = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
        receiptFilesProvider.overrideWithValue(
          ReceiptFiles(
            uploads: () async => Directory('${files.path}/uploads'),
            cache: () async => Directory('${files.path}/cache'),
          ),
        ),
        serverUrlStoreProvider.overrideWithValue(
          InMemoryServerUrlStore(Uri.parse('https://schplitt.example')),
        ),
        authConfigClientProvider.overrideWithValue(
          AuthConfigClient(
            FakeHttp(
              (_) => jsonResponse({
                'issuer': 'https://auth.example/realms/schplitt',
                'clientId': 'schplitt-app',
                'scopes': ['openid'],
                'resourceIndicator': false,
              }),
            ),
          ),
        ),
        initialSessionProvider.overrideWithValue(session),
        authenticatorProvider.overrideWithValue(authenticator),
        tokenStoreProvider.overrideWithValue(store),
        clockProvider.overrideWithValue(() => now),
      ],
    );
    addTearDown(container.dispose);
    return container;
  }

  test('a token that is still valid is used as it is', () async {
    final container = containerWith(
      sessionExpiringAt(now.add(const Duration(minutes: 5))),
    );

    final token = await container
        .read(authControllerProvider.notifier)
        .accessToken();

    expect(token, 'old');
    expect(authenticator.refreshes, 0);
  });

  test('a token about to expire is refreshed once for all callers', () async {
    final container = containerWith(
      sessionExpiringAt(now.add(const Duration(seconds: 10))),
    );
    final auth = container.read(authControllerProvider.notifier);

    final tokens = await Future.wait([
      auth.accessToken(),
      auth.accessToken(),
      auth.accessToken(),
    ]);

    expect(tokens, List.filled(3, accessTokenFor('fresh-1')));
    expect(authenticator.refreshes, 1);
    expect(store.session?.accessToken, accessTokenFor('fresh-1'));
    expect(
      container.read(authControllerProvider)?.accessToken,
      accessTokenFor('fresh-1'),
    );
  });

  test('forcing refreshes a valid token', () async {
    final container = containerWith(sessionExpiringAt(DateTime.utc(2100)));

    final token = await container
        .read(authControllerProvider.notifier)
        .accessToken(force: true);

    expect(token, accessTokenFor('fresh-1'));
  });

  test('a refused refresh signs the user out', () async {
    final container = containerWith(sessionExpiringAt(now));
    authenticator.refreshError = const SessionEndedException();

    await expectLater(
      container.read(authControllerProvider.notifier).accessToken(),
      throwsA(isA<SignedOutException>()),
    );
    expect(container.read(authControllerProvider), isNull);
    expect(store.session, isNull);
  });

  test('a refreshed token for another server signs the user out', () async {
    final container = containerWith(sessionExpiringAt(now));
    authenticator.audience = 'https://other.example';

    await expectLater(
      container.read(authControllerProvider.notifier).accessToken(),
      throwsA(isA<SignedOutException>()),
    );
    expect(container.read(authControllerProvider), isNull);
    expect(store.session, isNull);
  });

  test('a sign-in with a token for another server is refused', () async {
    final container = containerWith(null);
    authenticator.audience = ['https://other.example', 'account'];

    await expectLater(
      container.read(authControllerProvider.notifier).signIn(),
      throwsA(isA<ForeignSignInException>()),
    );
    expect(container.read(authControllerProvider), isNull);
    expect(store.session, isNull);
  });

  test('a sign-in with a token for this server is kept', () async {
    final container = containerWith(null);
    authenticator.audience = ['https://schplitt.example/', 'account'];

    await container.read(authControllerProvider.notifier).signIn();

    expect(store.session?.accessToken, startsWith('ey'));
  });

  test('an unreachable provider keeps the session', () async {
    final container = containerWith(sessionExpiringAt(now));
    authenticator.refreshError = Exception('offline');

    await expectLater(
      container.read(authControllerProvider.notifier).accessToken(),
      throwsA(isA<Exception>()),
    );
    expect(container.read(authControllerProvider), isNotNull);
    expect(store.session, isNotNull);
  });

  test('a refresh that ends after signing out changes nothing', () async {
    final container = containerWith(sessionExpiringAt(now));
    final auth = container.read(authControllerProvider.notifier);

    final token = auth.accessToken();
    await auth.forget();

    await expectLater(token, throwsA(isA<SignedOutException>()));
    expect(container.read(authControllerProvider), isNull);
    expect(store.session, isNull);
  });

  test('without a session there is no token', () async {
    final container = containerWith(null);

    await expectLater(
      container.read(authControllerProvider.notifier).accessToken(),
      throwsA(isA<SignedOutException>()),
    );
  });

  group('offline store', () {
    Future<void> leaveSomethingUnpushed() => SyncStore(db).enqueue(
      Mutation.deleteExpense(groupId: groupId, expenseId: uuid(10), version: 1),
    );

    Future<int> unpushed() async => (await db.select(db.outbox).get()).length;

    test('signing in again as the same user keeps it', () async {
      final container = containerWith(null);
      final auth = container.read(authControllerProvider.notifier);
      await auth.signIn();
      await leaveSomethingUnpushed();
      await auth.forget();

      await auth.signIn();

      expect(await unpushed(), 1);
    });

    test('signing in as someone else empties it', () async {
      final container = containerWith(null);
      final auth = container.read(authControllerProvider.notifier);
      await auth.signIn();
      await leaveSomethingUnpushed();
      await auth.forget();

      authenticator.subject = 'bruno';
      await auth.signIn();

      expect(await unpushed(), 0);
    });

    test('signing out empties it', () async {
      final container = containerWith(null);
      final auth = container.read(authControllerProvider.notifier);
      await auth.signIn();
      await leaveSomethingUnpushed();

      await auth.signOut();

      expect(await unpushed(), 0);
    });

    test('signing out deletes receipt files, waiting and downloaded', () async {
      final container = containerWith(null);
      final auth = container.read(authControllerProvider.notifier);
      await auth.signIn();
      final receiptFiles = container.read(receiptFilesProvider);
      await (await receiptFiles.upload('r-1')).writeAsString('photo');
      await (await receiptFiles.cached(
        'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa',
      )).writeAsString('photo');

      await auth.signOut();

      expect(files.listSync(recursive: true).whereType<File>(), isEmpty);
    });

    test('signing out keeps local groups and their receipt files', () async {
      final container = containerWith(null);
      final auth = container.read(authControllerProvider.notifier);
      await auth.signIn();
      final local = await LocalGroups(db, SyncStore(db)).create(
        name: 'Hütte',
        baseCurrency: 'EUR',
        myName: 'Ich',
        language: 'de',
      );
      await db
          .into(db.receiptUploads)
          .insert(
            ReceiptUploadsCompanion.insert(
              id: 'r-local',
              groupId: local,
              expenseId: 'e',
              mediaType: 'image/jpeg',
              size: 5,
              createdAt: DateTime.utc(2026, 11, 22),
            ),
          );
      final receiptFiles = container.read(receiptFilesProvider);
      await (await receiptFiles.upload('r-local')).writeAsString('photo');
      await (await receiptFiles.upload('r-server')).writeAsString('photo');

      await auth.signOut();

      expect([for (final g in await db.select(db.groups).get()) g.id], [local]);
      expect(await db.select(db.categories).get(), isNotEmpty);
      expect(
        [
          for (final file in files.listSync(recursive: true).whereType<File>())
            file.uri.pathSegments.last,
        ],
        ['r-local'],
      );
    });
  });

  test('reads the subject from the ID token', () {
    expect(
      sessionExpiringAt(DateTime.utc(2100), idToken: idTokenFor('u-1')).subject,
      'u-1',
    );
    expect(sessionExpiringAt(DateTime.utc(2100)).subject, isNull);
  });

  test('signing out forgets the session and tells the provider', () async {
    final container = containerWith(sessionExpiringAt(DateTime.utc(2100)));
    authenticator.revokes = false;

    final revoked = await container
        .read(authControllerProvider.notifier)
        .signOut();

    expect(revoked, isFalse);
    expect(authenticator.signOuts, 1);
    expect(container.read(authControllerProvider), isNull);
    expect(store.session, isNull);
  });

  test(
    'a deleted account is forgotten, at the provider only if asked',
    () async {
      for (final atProvider in [false, true]) {
        final container = containerWith(sessionExpiringAt(DateTime.utc(2100)));

        await container
            .read(authControllerProvider.notifier)
            .accountDeleted(signOutAtProvider: atProvider);

        expect(container.read(authControllerProvider), isNull);
        expect(store.session, isNull);
        expect(authenticator.signOuts, atProvider ? 1 : 0);
      }
    },
  );

  test('a stored session survives the round trip', () {
    final session = sessionExpiringAt(DateTime.utc(2026, 11, 15, 13));

    final read = AuthSession.fromJson(session.toJson());

    expect(read.accessToken, session.accessToken);
    expect(read.refreshToken, session.refreshToken);
    expect(read.accessTokenExpiresAt, session.accessTokenExpiresAt);
    expect(() => AuthSession.fromJson('{"issuer": 1}'), throwsFormatException);
    expect(session.toString(), isNot(contains('old')));
  });
}
