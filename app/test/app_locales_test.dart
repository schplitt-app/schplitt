import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:schplitt/app.dart';
import 'package:schplitt/l10n/app_localizations.dart';

void main() {
  Future<Locale> resolved(WidgetTester tester, List<Locale> device) async {
    tester.platformDispatcher.localesTestValue = device;
    addTearDown(tester.platformDispatcher.clearLocalesTestValue);
    late Locale locale;
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: appLocales,
        home: Builder(
          builder: (context) {
            locale = Localizations.localeOf(context);
            return const SizedBox();
          },
        ),
      ),
    );
    return locale;
  }

  testWidgets('a device language the app does not speak gets English', (
    tester,
  ) async {
    expect(
      await resolved(tester, const [Locale('fr', 'FR')]),
      const Locale('en'),
    );
  });

  testWidgets('a language the app speaks wins, even second', (tester) async {
    expect(
      await resolved(tester, const [Locale('fr', 'FR'), Locale('de', 'AT')]),
      const Locale('de'),
    );
  });

  test('offers every language the app speaks', () {
    expect(appLocales.toSet(), AppLocalizations.supportedLocales.toSet());
  });
}
