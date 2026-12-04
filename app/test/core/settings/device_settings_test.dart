import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:schplitt/core/settings/device_settings.dart';
import 'package:schplitt/core/theme/accent_palette.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

void main() {
  late SharedPreferencesWithCache preferences;

  setUp(() async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    preferences = await SharedPreferencesWithCache.create(
      cacheOptions: const SharedPreferencesWithCacheOptions(
        allowList: PreferencesDeviceSettingsStore.keys,
      ),
    );
  });

  test('starts with the defaults', () {
    expect(
      PreferencesDeviceSettingsStore(preferences).read(),
      const DeviceSettings(),
    );
  });

  test('keeps the choices and stores no defaults', () async {
    final store = PreferencesDeviceSettingsStore(preferences);
    const chosen = DeviceSettings(
      themeMode: ThemeMode.dark,
      accent: Accent.plum,
      language: 'en',
    );
    await store.write(chosen);
    expect(PreferencesDeviceSettingsStore(preferences).read(), chosen);

    await store.write(const DeviceSettings());
    expect(preferences.keys, isEmpty);
  });

  test('ignores values it does not know', () async {
    await preferences.setString(PreferencesDeviceSettingsStore.accentKey, 'x');
    await preferences.setString(
      PreferencesDeviceSettingsStore.themeModeKey,
      'sepia',
    );
    await preferences.setString(
      PreferencesDeviceSettingsStore.languageKey,
      'fr',
    );
    expect(
      PreferencesDeviceSettingsStore(preferences).read(),
      const DeviceSettings(),
    );
  });

  test('the controller shows and stores a change', () async {
    final store = PreferencesDeviceSettingsStore(preferences);
    final container = ProviderContainer(
      overrides: [deviceSettingsStoreProvider.overrideWithValue(store)],
    );
    addTearDown(container.dispose);
    final controller = container.read(deviceSettingsProvider.notifier);

    await controller.setAccent(Accent.ocean);
    await controller.setLanguage('de');
    await controller.setThemeMode(ThemeMode.light);
    expect(
      container.read(deviceSettingsProvider),
      const DeviceSettings(
        themeMode: ThemeMode.light,
        accent: Accent.ocean,
        language: 'de',
      ),
    );

    await controller.setLanguage(null);
    expect(container.read(deviceSettingsProvider).locale, isNull);
    expect(store.read().language, isNull);
  });
}
