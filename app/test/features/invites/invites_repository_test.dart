import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:schplitt/core/db/app_database.dart';
import 'package:schplitt/core/router.dart';
import 'package:schplitt/core/sync/sync_service.dart';
import 'package:schplitt/core/sync/sync_store.dart';
import 'package:schplitt/features/invites/data/invites_repository.dart';
import 'package:schplitt/features/invites/data/opened_invite.dart';
import 'package:schplitt/features/invites/domain/invite_link.dart';

import '../../helpers/fake_http.dart';
import '../../helpers/sync_fixtures.dart';

final Uri server = Uri.parse('https://schplitt.example');

Map<String, Object?> inviteJson({String? placeholderId, int? maxUses}) => {
  'id': uuid(50),
  'createdBy': alice,
  'placeholderId': placeholderId,
  'expiresAt': '2099-11-15T10:00:00Z',
  'maxUses': maxUses,
  'uses': 0,
  'createdAt': '2099-11-08T10:00:00Z',
};

void main() {
  late AppDatabase db;
  late SyncStore store;

  setUp(() {
    db = memoryDatabase();
    store = SyncStore(db);
  });
  tearDown(() => db.close());

  InvitesRepository repositoryWith(FakeHttp http) {
    final api = fakeApi(http);
    return InvitesRepository(api, server, SyncService(store, api));
  }

  Map<String, Object?> body(RequestOptions request) =>
      (request.data is String
              ? jsonDecode(request.data as String)
              : request.data)
          as Map<String, Object?>;

  test("creates a link on the app's server", () async {
    final http = FakeHttp(
      (_) => jsonResponse({'token': 'tok', 'invite': inviteJson(maxUses: 5)}),
    );

    final created = await repositoryWith(http)
        .create(groupId, expiresInHours: 24, maxUses: 5);

    expect(created.link.shared.toString(), '$server/invite#tok');
    final request = http.requests.single;
    expect(request.path, '/api/v1/groups/$groupId/invites');
    expect(body(request), {'expiresInHours': 24, 'maxUses': 5});
  });

  test('a personal invite has no limit of its own', () async {
    final http = FakeHttp(
      (_) => jsonResponse({
        'token': 'tok',
        'invite': inviteJson(placeholderId: carla, maxUses: 1),
      }),
    );

    await repositoryWith(http)
        .create(groupId, expiresInHours: 24, maxUses: 5, placeholderId: carla);

    expect(body(http.requests.single), {
      'expiresInHours': 24,
      'placeholderId': carla,
    });
  });

  test('joining fetches the groups, so the new one is there', () async {
    final http = FakeHttp((request) {
      return switch (request.path) {
        '/api/v1/invites/accept' => jsonResponse({
          'groupId': groupId,
          'memberId': alice,
          'joined': true,
        }),
        '/api/v1/currencies' => jsonResponse([]),
        '/api/v1/groups' => jsonResponse([
          {
            'id': groupId,
            'name': 'Rom 2027',
            'baseCurrency': 'EUR',
            'role': 'member',
            'version': 1,
          },
        ]),
        _ => jsonResponse(pullJson(complete: true)),
      };
    });

    final joined = await repositoryWith(http).accept('tok');

    expect(joined.groupId, groupId);
    expect(joined.fetched, isTrue);
    expect(body(http.requests.first), {'token': 'tok'});
    expect(await db.select(db.groups).get(), hasLength(1));
  });

  test('joined but offline afterwards, the group comes later', () async {
    final http = FakeHttp(
      (request) => request.path == '/api/v1/invites/accept'
          ? jsonResponse({
              'groupId': groupId,
              'memberId': alice,
              'joined': true,
            })
          : throw DioException.connectionError(
              requestOptions: request,
              reason: 'offline',
            ),
    );

    final joined = await repositoryWith(http).accept('tok');

    expect(joined.fetched, isFalse);
  });

  test('an incoming link opens the invite page', () async {
    final links = StreamController<Uri>();
    addTearDown(links.close);
    final router = GoRouter(
      initialLocation: Routes.groups,
      routes: [
        GoRoute(
          path: Routes.groups,
          builder: (_, _) => throw UnimplementedError(),
        ),
        GoRoute(
          path: Routes.invite,
          builder: (_, _) => throw UnimplementedError(),
        ),
        GoRoute(
          path: Routes.signIn,
          builder: (_, _) => throw UnimplementedError(),
        ),
      ],
    );
    addTearDown(router.dispose);
    final container = ProviderContainer(
      overrides: [
        incomingLinksProvider.overrideWithValue(links.stream),
        routerProvider.overrideWithValue(router),
      ],
    );
    addTearDown(container.dispose);
    container.listen(inviteLinkHandlerProvider, (_, _) {});

    links.add(Uri.parse('$server/invite#tok'));
    await Future<void>.delayed(Duration.zero);

    expect(
      container.read(openedInviteProvider)?.link,
      InviteLink(server: server, token: 'tok'),
    );
    expect(router.routeInformationProvider.value.uri.path, Routes.invite);

    // Not an invite at all, e.g. the sign-in's redirect on iOS.
    container.read(openedInviteProvider.notifier).close();
    links.add(Uri.parse('de.schepel.schplitt://oauth?code=x'));
    await Future<void>.delayed(Duration.zero);
    expect(container.read(openedInviteProvider), isNull);

    links.add(Uri.parse('$server/invite'));
    await Future<void>.delayed(Duration.zero);
    expect(container.read(openedInviteProvider), isNotNull);
    expect(container.read(openedInviteProvider)?.link, isNull);

    // Back from signing up in the browser: to the sign-in, not an invite.
    container.read(openedInviteProvider.notifier).close();
    links.add(Uri.parse('schplitt://signed-up'));
    await Future<void>.delayed(Duration.zero);
    expect(container.read(openedInviteProvider), isNull);
    expect(
      router.routeInformationProvider.value.uri.toString(),
      Routes.signedUp,
    );
  });
}
