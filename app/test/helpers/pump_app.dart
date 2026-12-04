import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:schplitt/app.dart';
import 'package:schplitt/core/theme/app_theme.dart';
import 'package:schplitt/l10n/app_localizations.dart';

extension PumpApp on WidgetTester {
  /// Shows [child] in the app's theme with German texts.
  Future<void> pumpApp(
    Widget child, {
    List<Override> overrides = const [],
    Size size = const Size(400, 800),
  }) async {
    view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    addTearDown(view.reset);
    await pumpWidget(
      ProviderScope(
        overrides: overrides,
        retry: (_, _) => null,
        child: MaterialApp(
          theme: schplittTheme(Brightness.light),
          locale: const Locale('de'),
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: child,
        ),
      ),
    );
  }

  /// Like [pumpApp], with [router] deciding what shows.
  Future<void> pumpRouterApp(
    GoRouter router, {
    List<Override> overrides = const [],
  }) async {
    await pumpWidget(
      ProviderScope(
        overrides: overrides,
        retry: (_, _) => null,
        child: MaterialApp.router(
          theme: schplittTheme(Brightness.light),
          locale: const Locale('de'),
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          routerConfig: router,
        ),
      ),
    );
  }
}
