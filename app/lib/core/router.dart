import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:schplitt/core/auth/auth_controller.dart';
import 'package:schplitt/core/layout/adaptive_shell.dart';
import 'package:schplitt/core/settings/device_settings.dart';
import 'package:schplitt/core/settings/server_url.dart';
import 'package:schplitt/features/account/presentation/account_page.dart';
import 'package:schplitt/features/account/presentation/account_pending_page.dart';
import 'package:schplitt/features/auth/presentation/sign_in_page.dart';
import 'package:schplitt/features/groups/presentation/group_page.dart';
import 'package:schplitt/features/groups/presentation/groups_page.dart';
import 'package:schplitt/features/invites/presentation/invite_page.dart';
import 'package:schplitt/features/server_setup/presentation/server_setup_page.dart';

abstract final class Routes {
  static const setup = '/setup';
  static const signIn = '/sign-in';

  /// The sign-in page, which starts signing in at once: the user just
  /// signed up in the browser.
  static const signedUp = '/sign-in?signed-up';
  static const groups = '/groups';
  static const account = '/account';

  /// The invite the user opened (`openedInviteProvider`).
  static const invite = '/invite';

  static String group(String id) => '$groups/$id';

  /// Where guests connect to a server: the sign-in, or first the setup if
  /// the app has no server. Back leads to [from] again ([upFrom]).
  static String connect({required bool hasServer, required Uri from}) =>
      _from(hasServer ? signIn : setup, from);

  /// The setup, opened from the sign-in at [location] to change the server.
  static String changeServer(Uri location) =>
      _from(setup, _withoutSignedUp(location));

  /// The sign-in after the setup at [location]: the one it was opened
  /// from, or a new one that leads back to where the setup did.
  static String afterSetup(Uri location) {
    final from = location.queryParameters[_fromParameter];
    if (from == null) return signIn;
    final origin = Uri.tryParse(from);
    return origin?.path == signIn ? from : _from(signIn, Uri(path: from));
  }

  static const _fromParameter = 'from';

  static String _from(String path, Uri from) =>
      Uri(path: path, queryParameters: {_fromParameter: '$from'}).toString();

  /// Going back to it must not start signing in by itself.
  static Uri _withoutSignedUp(Uri location) => Uri(
    path: location.path,
    queryParameters: switch (location.queryParameters[_fromParameter]) {
      final from? => {_fromParameter: from},
      null => null,
    },
  );
}

/// Where back leads from [location], one of the pages outside the tabs;
/// `null` if it leaves the app. The one rule for all of them: back goes up
/// one level, and only the top level leaves the app. Pages within the tabs
/// follow it through their navigators and `AdaptiveShell`.
///
/// The target may itself redirect ([redirectFor]): the invite leads to the
/// groups, which signed out means to the sign-in or the setup.
String? upFrom({
  required Uri location,
  required bool hasServer,
  bool guestMode = false,
}) {
  if (location.path == Routes.invite) return Routes.groups;
  final from = Uri.tryParse(
    location.queryParameters[Routes._fromParameter] ?? '',
  );
  if (location.path == Routes.setup &&
      from?.path == Routes.signIn &&
      !from!.hasAuthority &&
      (hasServer || guestMode)) {
    return '$from';
  }
  // Signed out, only guests have pages below the sign-in and the setup.
  if (!guestMode) return null;
  return from != null && _isInTabs(from) ? from.path : Routes.groups;
}

bool _isInTabs(Uri location) {
  if (location.hasScheme || location.hasAuthority) return false;
  return location.path == Routes.account ||
      location.path == Routes.groups ||
      (location.pathSegments.length == 2 &&
          location.path.startsWith('${Routes.groups}/'));
}

/// Where to go instead of [location], or `null` to stay: without a server
/// to the setup, signed out to the sign-in, signed in away from both. In
/// guest mode (ADR 0007) everything stays open while signed out. The
/// invite page is always open: it signs in or chooses the server itself.
@visibleForTesting
String? redirectFor({
  required String location,
  required bool hasServer,
  required bool signedIn,
  bool guestMode = false,
}) {
  if (location == Routes.invite) return null;
  if (signedIn) {
    return location == Routes.signIn || location == Routes.setup
        ? Routes.groups
        : null;
  }
  if (guestMode) return null;
  if (!hasServer) return location == Routes.setup ? null : Routes.setup;
  // Signed-out users may go back to change the server.
  return location == Routes.signIn || location == Routes.setup
      ? null
      : Routes.signIn;
}

final routerProvider = Provider<GoRouter>((ref) {
  final refresh = ValueNotifier(0);
  ref
    ..listen(serverUrlProvider, (_, _) => refresh.value++)
    ..listen(authControllerProvider, (_, _) => refresh.value++)
    ..listen(
      deviceSettingsProvider.select((settings) => settings.guestMode),
      (_, _) => refresh.value++,
    );

  // Read anew whenever the routes are built, as after each refresh.
  String? up(GoRouterState state) => upFrom(
    location: state.uri,
    hasServer: ref.read(serverUrlProvider) != null,
    guestMode: ref.read(deviceSettingsProvider).guestMode,
  );

  final router = GoRouter(
    initialLocation: Routes.groups,
    refreshListenable: refresh,
    redirect: (context, state) => redirectFor(
      location: state.matchedLocation,
      hasServer: ref.read(serverUrlProvider) != null,
      signedIn: ref.read(authControllerProvider) != null,
      guestMode: ref.read(deviceSettingsProvider).guestMode,
    ),
    routes: [
      GoRoute(
        path: Routes.setup,
        builder: (context, state) => ServerSetupPage(up: up(state)),
      ),
      GoRoute(
        path: Routes.signIn,
        builder: (context, state) => SignInPage(
          up: up(state),
          signedUp: state.uri.queryParameters.containsKey('signed-up'),
        ),
      ),
      GoRoute(
        path: Routes.invite,
        builder: (context, state) => InvitePage(up: up(state)),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => AccountApprovalGate(
          child: AdaptiveShell(
            shell: shell,
            inPage: AdaptiveShell.isPage(state.uri),
          ),
        ),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.groups,
                builder: (context, state) => const GroupsPage(),
                routes: [
                  GoRoute(
                    path: ':groupId',
                    pageBuilder: (context, state) {
                      final id = state.pathParameters['groupId']!;
                      // Wide screens keep the list and show the group
                      // next to it.
                      return isWide(context)
                          ? NoTransitionPage(
                              key: state.pageKey,
                              child: GroupsPage(selectedGroupId: id),
                            )
                          : MaterialPage(
                              key: state.pageKey,
                              child: PageInTab(child: GroupPage(groupId: id)),
                            );
                    },
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.account,
                builder: (context, state) => const AccountPage(),
              ),
            ],
          ),
        ],
      ),
    ],
  );
  ref.onDispose(() {
    router.dispose();
    refresh.dispose();
  });
  return router;
});
