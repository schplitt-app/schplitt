import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:schplitt/core/theme/accent_palette.dart';
import 'package:schplitt/l10n/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// What this device shows, whoever is signed in (ADR 0004): light or dark,
/// the primary colour and the language. Not synced with the account.
@immutable
class DeviceSettings {
  const DeviceSettings({
    this.themeMode = ThemeMode.system,
    this.accent = Accent.jade,
    this.language,
    this.guestName,
  });

  final ThemeMode themeMode;
  final Accent accent;

  /// A language code the app speaks, such as `de`; `null` follows the
  /// device.
  final String? language;

  /// The user's name in local groups (ADR 0007); set once the user chose
  /// to use the app without an account.
  final String? guestName;

  /// Whether the user chose to use the app without an account.
  bool get guestMode => guestName != null;

  /// The locale for [MaterialApp.locale]; `null` follows the device.
  Locale? get locale => language == null ? null : Locale(language!);

  DeviceSettings copyWith({
    ThemeMode? themeMode,
    Accent? accent,
    String? Function()? language,
    String? Function()? guestName,
  }) => DeviceSettings(
    themeMode: themeMode ?? this.themeMode,
    accent: accent ?? this.accent,
    language: language == null ? this.language : language(),
    guestName: guestName == null ? this.guestName : guestName(),
  );

  @override
  bool operator ==(Object other) =>
      other is DeviceSettings &&
      other.themeMode == themeMode &&
      other.accent == accent &&
      other.language == language &&
      other.guestName == guestName;

  @override
  int get hashCode => Object.hash(themeMode, accent, language, guestName);
}

/// Keeps [DeviceSettings] between starts.
abstract interface class DeviceSettingsStore {
  DeviceSettings read();
  Future<void> write(DeviceSettings settings);
}

/// [DeviceSettingsStore] in shared preferences; defaults are not stored.
class PreferencesDeviceSettingsStore implements DeviceSettingsStore {
  PreferencesDeviceSettingsStore(this._preferences);

  static const themeModeKey = 'theme_mode';
  static const accentKey = 'accent';
  static const languageKey = 'language';
  static const guestNameKey = 'guest_name';
  static const Set<String> keys = {
    themeModeKey,
    accentKey,
    languageKey,
    guestNameKey,
  };

  final SharedPreferencesWithCache _preferences;

  @override
  DeviceSettings read() {
    final themeMode = _preferences.getString(themeModeKey);
    final accent = _preferences.getString(accentKey);
    final language = _preferences.getString(languageKey);
    return DeviceSettings(
      themeMode: ThemeMode.values.asNameMap()[themeMode] ?? ThemeMode.system,
      accent: Accent.values.asNameMap()[accent] ?? Accent.jade,
      // One the app no longer speaks follows the device.
      language:
          AppLocalizations.supportedLocales.any(
            (locale) => locale.languageCode == language,
          )
          ? language
          : null,
      guestName: _preferences.getString(guestNameKey),
    );
  }

  @override
  Future<void> write(DeviceSettings settings) async {
    await _put(
      themeModeKey,
      settings.themeMode == ThemeMode.system ? null : settings.themeMode.name,
    );
    await _put(
      accentKey,
      settings.accent == Accent.jade ? null : settings.accent.name,
    );
    await _put(languageKey, settings.language);
    await _put(guestNameKey, settings.guestName);
  }

  Future<void> _put(String key, String? value) => value == null
      ? _preferences.remove(key)
      : _preferences.setString(key, value);
}

/// Keeps the settings only while the app runs; `main` sets the stored one.
class MemoryDeviceSettingsStore implements DeviceSettingsStore {
  DeviceSettings _settings = const DeviceSettings();

  @override
  DeviceSettings read() => _settings;

  @override
  Future<void> write(DeviceSettings settings) async => _settings = settings;
}

/// Set in `main`; tests get one that forgets.
final deviceSettingsStoreProvider = Provider<DeviceSettingsStore>(
  (ref) => MemoryDeviceSettingsStore(),
);

final deviceSettingsProvider =
    NotifierProvider<DeviceSettingsController, DeviceSettings>(
      DeviceSettingsController.new,
    );

class DeviceSettingsController extends Notifier<DeviceSettings> {
  @override
  DeviceSettings build() => ref.watch(deviceSettingsStoreProvider).read();

  Future<void> setThemeMode(ThemeMode themeMode) =>
      _set(state.copyWith(themeMode: themeMode));

  Future<void> setAccent(Accent accent) => _set(state.copyWith(accent: accent));

  /// [language] `null` follows the device.
  Future<void> setLanguage(String? language) =>
      _set(state.copyWith(language: () => language));

  /// The user's name in local groups; the first call starts guest mode.
  Future<void> setGuestName(String name) =>
      _set(state.copyWith(guestName: () => name));

  Future<void> _set(DeviceSettings settings) async {
    // Shown at once; a failed write only loses it at the next start.
    state = settings;
    try {
      await ref.read(deviceSettingsStoreProvider).write(settings);
    } on Exception catch (error) {
      debugPrint('Storing the device settings failed: $error');
    }
  }
}
