import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:schplitt/core/router.dart';
import 'package:schplitt/core/settings/device_settings.dart';
import 'package:schplitt/core/sync/sync_controller.dart';
import 'package:schplitt/core/theme/app_theme.dart';
import 'package:schplitt/features/invites/data/opened_invite.dart';
import 'package:schplitt/l10n/app_localizations.dart';

/// The app's languages, English first: with "Automatic" and a device
/// language the app does not speak, Flutter takes the first one, as
/// notifications do (`localeOf`).
final List<Locale> appLocales = [
  const Locale('en'),
  ...AppLocalizations.supportedLocales.where(
    (locale) => locale.languageCode != 'en',
  ),
];

/// The app's texts plus Flutter's, Material's and Cupertino's from
/// `material_ui`. `AppLocalizations.localizationsDelegates` would bring
/// those of `flutter_localizations`, which `material_ui` widgets ignore.
const List<LocalizationsDelegate<dynamic>> appLocalizationsDelegates = [
  AppLocalizations.delegate,
  ...GlobalMaterialLocalizations.delegates,
];

class SchplittApp extends ConsumerWidget {
  const SchplittApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Keeps syncing alive while the app runs (ADR 0007).
    ref
      ..listen(syncControllerProvider, (_, _) {})
      // Opens invite links while the app runs (ADR 0004).
      ..listen(inviteLinkHandlerProvider, (_, _) {});
    final settings = ref.watch(deviceSettingsProvider);
    return MaterialApp.router(
      onGenerateTitle: (context) => AppLocalizations.of(context).appName,
      theme: schplittTheme(Brightness.light, accent: settings.accent),
      darkTheme: schplittTheme(Brightness.dark, accent: settings.accent),
      themeMode: settings.themeMode,
      locale: settings.locale,
      localizationsDelegates: appLocalizationsDelegates,
      supportedLocales: appLocales,
      routerConfig: ref.watch(routerProvider),
    );
  }
}
