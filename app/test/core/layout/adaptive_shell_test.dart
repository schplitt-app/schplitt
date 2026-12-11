import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:schplitt/core/layout/adaptive_shell.dart';

import '../../helpers/pump_app.dart';

void main() {
  GoRouter router() => GoRouter(
    initialLocation: '/groups',
    routes: [
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => AdaptiveShell(
          shell: shell,
          inPage: AdaptiveShell.isPage(state.uri),
        ),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/groups',
                builder: (context, state) => const Text('Groups page'),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/account',
                builder: (context, state) => const Text('Account page'),
                routes: [
                  GoRoute(
                    path: 'detail',
                    builder: (context, state) => const Text('Detail page'),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    ],
  );

  /// Sends the system's back, as the button or gesture does; returns
  /// whether the app handled it instead of leaving.
  Future<bool> back(WidgetTester tester) async {
    final handled = await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    return handled;
  }

  testWidgets('back from the account leads to the groups', (tester) async {
    final app = router();
    await tester.pumpRouterApp(app);
    await tester.tap(find.text('Konto'));
    await tester.pumpAndSettle();
    expect(find.text('Account page'), findsOneWidget);

    expect(await back(tester), isTrue);
    expect(find.text('Groups page'), findsOneWidget);
    expect(find.text('Account page'), findsNothing);
  });

  testWidgets('a page within a tab closes first', (tester) async {
    final app = router();
    await tester.pumpRouterApp(app);
    await tester.tap(find.text('Konto'));
    await tester.pumpAndSettle();
    unawaited(app.push('/account/detail'));
    await tester.pumpAndSettle();

    expect(await back(tester), isTrue);
    expect(find.text('Account page'), findsOneWidget);
    expect(await back(tester), isTrue);
    expect(find.text('Groups page'), findsOneWidget);
  });

  testWidgets('a page within a tab hides the bar on phones', (tester) async {
    final app = router();
    await tester.pumpRouterApp(app);
    expect(find.byType(NavigationBar), findsOneWidget);
    unawaited(app.push('/account/detail'));
    await tester.pumpAndSettle();

    expect(find.text('Detail page'), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
    expect(await back(tester), isTrue);
    expect(find.byType(NavigationBar), findsOneWidget);
  });

  testWidgets('back from the groups leaves the app', (tester) async {
    await tester.pumpRouterApp(router());
    expect(await back(tester), isFalse);
  });
}
