import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:schplitt/core/auth/auth_config_client.dart';
import 'package:schplitt/core/auth/auth_controller.dart';
import 'package:schplitt/core/auth/authenticator.dart';
import 'package:schplitt/core/auth/token_store.dart';
import 'package:schplitt/core/db/app_database.dart';
import 'package:schplitt/core/router.dart';
import 'package:schplitt/core/settings/server_url.dart';
import 'package:schplitt/core/sync/receipt_files.dart';
import 'package:schplitt/features/invites/data/invites_repository.dart';
import 'package:schplitt/features/invites/data/opened_invite.dart';
import 'package:schplitt/features/invites/domain/invite_link.dart';
import 'package:schplitt/features/invites/presentation/invite_page.dart';

import '../../helpers/fake_http.dart';
import '../../helpers/fakes.dart';
import '../../helpers/pump_app.dart';
import '../../helpers/sync_fixtures.dart';

const token = 'secret-token';
final Uri home = Uri.parse('https://schplitt.example');
final Uri other = Uri.parse('https://other.example');

final Map<String, Object?> preview = {
  'groupName': 'Rom 2027',
  'memberCount': 4,
  'invitedBy': 'Alice',
  'placeholderName': null,
  'expiresAt': '2099-11-15T10:00:00Z',
};

/// Joins the group without a server; records the tokens.
class FakeInvites implements InvitesRepository {
  FakeInvites(this.answer);

  final Future<JoinedGroup> Function() answer;
  final accepted = <String>[];

  @override
  Future<JoinedGroup> accept(String token) {
    accepted.add(token);
    return answer();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Opened with [link] from the start.
class _Opened extends OpenedInviteController {
  _Opened(this.link);

  final InviteLink? link;

  @override
  OpenedInvite? build() => OpenedInvite(link);
}

/// A problem as the server sends it.
Never refuse(String code, int status) => throw DioException.badResponse(
  statusCode: status,
  requestOptions: RequestOptions(),
  response: Response(
    requestOptions: RequestOptions(),
    statusCode: status,
    data: {'code': code},
  ),
);

void main() {
  late FakeHttp previews;
  late InMemoryServerUrlStore servers;
  late FakeInvites invites;
  late AppDatabase db;

  setUp(() => db = memoryDatabase());
  tearDown(() => db.close());

  Future<void> pumpPage(
    WidgetTester tester, {
    required InviteLink? link,
    Uri? server,
    bool signedIn = false,
    ResponseBody Function(RequestOptions)? previewAnswer,
    Future<JoinedGroup> Function()? join,
    FakeAuthenticator? authenticator,
  }) async {
    previews = FakeHttp(previewAnswer ?? (_) => jsonResponse(preview));
    servers = InMemoryServerUrlStore(server);
    invites = FakeInvites(
      join ?? () async => JoinedGroup(groupId, fetched: true),
    );
    final router = GoRouter(
      initialLocation: Routes.invite,
      routes: [
        GoRoute(path: Routes.invite, builder: (_, _) => const InvitePage()),
        GoRoute(path: Routes.groups, builder: (_, _) => const Text('groups')),
        GoRoute(
          path: '${Routes.groups}/:id',
          builder: (_, state) => Text('group ${state.pathParameters['id']}'),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpRouterApp(
      router,
      overrides: [
        serverUrlStoreProvider.overrideWithValue(servers),
        initialSessionProvider.overrideWithValue(
          signedIn ? sessionExpiringAt(DateTime.utc(2100)) : null,
        ),
        tokenStoreProvider.overrideWithValue(InMemoryTokenStore()),
        databaseProvider.overrideWithValue(db),
        receiptFilesProvider.overrideWithValue(noReceiptFiles()),
        authenticatorProvider.overrideWithValue(
          authenticator ?? FakeAuthenticator(),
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
        invitePreviewerProvider.overrideWithValue(InvitePreviewer(previews)),
        invitesRepositoryProvider.overrideWithValue(invites),
        openedInviteProvider.overrideWith(() => _Opened(link)),
      ],
    );
    await tester.pumpAndSettle();
  }

  testWidgets('shows where the invite leads and joins', (tester) async {
    await pumpPage(
      tester,
      link: InviteLink(server: home, token: token),
      server: home,
      signedIn: true,
    );

    expect(find.text('Alice lädt dich ein in'), findsOneWidget);
    expect(find.text('Rom 2027'), findsOneWidget);
    expect(find.textContaining('4 Mitglieder'), findsOneWidget);
    // The preview asks the invite's server with the token in the body.
    final request = previews.requests.single;
    expect(request.uri.toString(), '$home/api/v1/invites/preview');
    expect(request.uri.toString(), isNot(contains(token)));

    await tester.tap(find.text('Beitreten'));
    await tester.pumpAndSettle();

    expect(invites.accepted, [token]);
    expect(find.text('group $groupId'), findsOneWidget);
  });

  testWidgets('without the group yet, joins and goes to the groups', (
    tester,
  ) async {
    await pumpPage(
      tester,
      link: InviteLink(server: home, token: token),
      server: home,
      signedIn: true,
      join: () async => JoinedGroup(groupId, fetched: false),
    );

    await tester.tap(find.text('Beitreten'));
    await tester.pumpAndSettle();

    expect(find.text('groups'), findsOneWidget);
  });

  testWidgets('signed out on the same server, signs in first', (tester) async {
    await pumpPage(
      tester,
      link: InviteLink(server: home, token: token),
      server: home,
    );

    await tester.tap(find.text('Anmelden und beitreten'));
    await tester.pumpAndSettle();

    expect(find.text('Beitreten'), findsOneWidget);
    expect(invites.accepted, isEmpty);
  });

  testWidgets("signed out, connects to the invite's server", (tester) async {
    await pumpPage(
      tester,
      link: InviteLink(server: other, token: token),
      server: home,
      // Tokens from the other server's provider name it (ADR 0002).
      authenticator: FakeAuthenticator()..audience = '$other',
    );

    expect(
      find.textContaining('gehört zum Server other.example'),
      findsOneWidget,
    );
    expect(find.textContaining('mit schplitt.example verbunden'), findsOne);
    await tester.tap(find.text('Mit other.example verbinden und anmelden'));
    await tester.pumpAndSettle();

    expect(servers.url, other);
    expect(find.text('Beitreten'), findsOneWidget);
  });

  testWidgets('signed in elsewhere, asks to sign out first', (tester) async {
    await pumpPage(
      tester,
      link: InviteLink(server: other, token: token),
      server: home,
      signedIn: true,
    );

    expect(find.text('Einladung für einen anderen Server'), findsOne);
    expect(find.textContaining('Melde dich unter „Konto“ ab'), findsOne);
    expect(find.byType(FilledButton), findsNothing);
    expect(servers.url, home);
    // The other server is not even asked.
    expect(previews.requests, isEmpty);
  });

  testWidgets('explains a link that no longer works', (tester) async {
    await pumpPage(
      tester,
      link: InviteLink(server: home, token: token),
      server: home,
      signedIn: true,
      previewAnswer: (_) =>
          jsonResponse({'code': 'invalid_invite'}, status: 404),
    );

    expect(find.text('Dieser Link funktioniert nicht'), findsOneWidget);
  });

  testWidgets('says why a personal invite is refused', (tester) async {
    await pumpPage(
      tester,
      link: InviteLink(server: home, token: token),
      server: home,
      signedIn: true,
      join: () async => refuse('already_member', 409),
    );

    await tester.tap(find.text('Beitreten'));
    await tester.pumpAndSettle();

    expect(find.text('Du kannst diese Einladung nicht annehmen'), findsOne);
  });

  testWidgets('a cut-off link asks to open it again', (tester) async {
    await pumpPage(tester, link: null);

    expect(find.textContaining('noch einmal vollständig'), findsOneWidget);
    await tester.tap(find.text('Zu deinen Gruppen'));
    await tester.pumpAndSettle();
    expect(find.text('groups'), findsOneWidget);
  });

  testWidgets('a cancelled sign-in keeps the previous server', (tester) async {
    await pumpPage(
      tester,
      link: InviteLink(server: other, token: token),
      server: home,
      authenticator: FakeAuthenticator()
        ..signInError = const SignInCancelledException(),
    );

    await tester.tap(find.text('Mit other.example verbinden und anmelden'));
    await tester.pumpAndSettle();

    expect(servers.url, home);
    expect(find.text('Mit other.example verbinden und anmelden'), findsOne);
  });

  testWidgets('a new link replaces the outcome of the last one', (
    tester,
  ) async {
    await pumpPage(
      tester,
      link: InviteLink(server: home, token: token),
      server: home,
      signedIn: true,
      join: () async => refuse('invalid_invite', 404),
    );
    await tester.tap(find.text('Beitreten'));
    await tester.pumpAndSettle();
    expect(find.text('Dieser Link funktioniert nicht'), findsOneWidget);

    final container = ProviderScope.containerOf(
      tester.element(find.byType(InvitePage)),
    );
    container
        .read(openedInviteProvider.notifier)
        .open(InviteLink(server: home, token: 'another-token'));
    await tester.pumpAndSettle();

    expect(find.text('Beitreten'), findsOneWidget);
  });
}
