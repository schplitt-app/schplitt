import 'dart:async';

import 'package:flutter/services.dart';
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
                    builder: (context, state) =>
                        const PageInTab(child: Text('Detail page')),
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

  /// Android's predictive back gesture, swiped from the left edge to the
  /// end.
  Future<void> swipeBack(WidgetTester tester) async {
    Future<void> send(String method, [Map<String, Object>? arguments]) =>
        tester.binding.defaultBinaryMessenger.handlePlatformMessage(
          'flutter/backgesture',
          const StandardMethodCodec().encodeMethodCall(
            MethodCall(method, arguments),
          ),
          (_) {},
        );
    await send('startBackGesture', {
      'touchOffset': [5.0, 300.0],
      'progress': 0.0,
      'swipeEdge': 0,
    });
    await tester.pump();
    await send('updateBackGestureProgress', {
      'x': 100.0,
      'y': 300.0,
      'progress': 0.35,
      'swipeEdge': 0,
    });
    await tester.pumpAndSettle();
    await send('commitBackGesture');
    await tester.pumpAndSettle();
  }

  group('the back gesture over a page within a tab', () {
    Future<GoRouter> openDetail(WidgetTester tester) async {
      final app = router();
      await tester.pumpRouterApp(app);
      await tester.tap(find.text('Konto'));
      await tester.pumpAndSettle();
      unawaited(app.push('/account/detail'));
      await tester.pumpAndSettle();
      return app;
    }

    BuildContext detail(WidgetTester tester) =>
        tester.element(find.text('Detail page'));

    testWidgets('closes a form above it, not the page', (tester) async {
      final app = await openDetail(tester);
      // As showEntryForm opens a form on phones.
      Navigator.of(detail(tester), rootNavigator: true).push(
        MaterialPageRoute<void>(
          fullscreenDialog: true,
          builder: (_) => const Scaffold(body: Text('Form')),
        ),
      );
      await tester.pumpAndSettle();

      await swipeBack(tester);
      expect(find.text('Form'), findsNothing);
      expect(app.state.uri.path, '/account/detail');
      expect(find.text('Detail page'), findsOneWidget);
    });

    testWidgets('closes a dialog above it, not the page', (tester) async {
      final app = await openDetail(tester);
      showDialog<void>(
        context: detail(tester),
        builder: (_) => const AlertDialog(content: Text('Dialog')),
      );
      await tester.pumpAndSettle();

      await swipeBack(tester);
      expect(find.text('Dialog'), findsNothing);
      expect(app.state.uri.path, '/account/detail');
    });

    testWidgets('closes the page when nothing covers it', (tester) async {
      final app = await openDetail(tester);
      await swipeBack(tester);
      expect(app.state.uri.path, '/account');
    });
  });

  testWidgets('back from the groups leaves the app', (tester) async {
    await tester.pumpRouterApp(router());
    expect(await back(tester), isFalse);
  });
}
