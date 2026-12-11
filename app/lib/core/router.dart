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
        builder: (context, state) => const ServerSetupPage(),
      ),
      GoRoute(
        path: Routes.signIn,
        builder: (context, state) => SignInPage(
          signedUp: state.uri.queryParameters.containsKey('signed-up'),
        ),
      ),
      GoRoute(
        path: Routes.invite,
        builder: (context, state) => const InvitePage(),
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
                              child: GroupPage(groupId: id),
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
