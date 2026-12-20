import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:material_ui/material_ui.dart';
import 'package:schplitt/app.dart';
import 'package:schplitt/core/auth/auth_controller.dart';
import 'package:schplitt/core/auth/token_store.dart';
import 'package:schplitt/core/db/app_database.dart';
import 'package:schplitt/core/push/device_registration.dart';
import 'package:schplitt/core/push/push_controller.dart';
import 'package:schplitt/core/settings/device_settings.dart';
import 'package:schplitt/core/settings/server_url.dart';
import 'package:schplitt/core/sync/receipt_files.dart';
import 'package:schplitt/features/about/data/font_licenses.dart';
import 'package:schplitt/features/app_actions/data/app_actions_channel.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  registerFontLicenses();
  final preferences = await SharedPreferencesWithCache.create(
    cacheOptions: const SharedPreferencesWithCacheOptions(
      allowList: {
        PreferencesServerUrlStore.key,
        ...PreferencesPushDeviceStore.keys,
        ...PreferencesDeviceSettingsStore.keys,
      },
    ),
  );
  const tokenStore = SecureTokenStore(FlutterSecureStorage());
  final serverUrlStore = PreferencesServerUrlStore(preferences);
  // Read before the first frame, so the router knows where to start.
  final session = await tokenStore.read();
  final database = AppDatabase.open();
  // The store belongs to whoever is signed in, also for sessions from
  // before it remembered its owner.
  final server = serverUrlStore.read();
  if (session != null && server != null) {
    if (storeOwner(server, session) case final owner?) {
      if (await database.claimFor(owner)) {
        await ReceiptFiles.device().clear(
          keep: await database.localUploadIds(),
        );
      }
    }
  }

  // Reads the push controller and the app actions before the first frame,
  // which never comes when a push or an assistant started the app without
  // a window (ADR 0008, ADR 0012).
  final container =
      ProviderContainer(
          overrides: [
            serverUrlStoreProvider.overrideWithValue(serverUrlStore),
            deviceSettingsStoreProvider.overrideWithValue(
              PreferencesDeviceSettingsStore(preferences),
            ),
            tokenStoreProvider.overrideWithValue(tokenStore),
            initialSessionProvider.overrideWithValue(session),
            databaseProvider.overrideWithValue(database),
            pushDeviceStoreProvider.overrideWithValue(
              PreferencesPushDeviceStore(preferences),
            ),
          ],
          // Screens offer to try again themselves.
          retry: (_, _) => null,
        )
        ..read(pushControllerProvider)
        ..read(appActionsChannelProvider);

  runApp(
    UncontrolledProviderScope(container: container, child: const SchplittApp()),
  );
}
