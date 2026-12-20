import 'dart:io';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:schplitt/core/api/api_client.dart';

/// This build and the device it runs on, as a bug report needs them.
class AppInfo {
  const AppInfo({
    required this.version,
    required this.variant,
    this.system,
    this.device,
  });

  /// Version and build number, e.g. `0.1.0 (40000008)`.
  final String version;

  /// The flavor (ADR 0008): `play` or `foss`; on iOS there is only one.
  final String? variant;

  /// E.g. `Android 16 (API 36)`.
  final String? system;

  /// Maker and model, never the name the owner gave the device.
  final String? device;

  /// The lines to paste into a bug report. English whatever the app's
  /// language, for whoever reads it, and nothing about the user or the
  /// server's address.
  String report({required String? server}) => [
    'Schplitt app: $version',
    if (variant != null) 'Variant: $variant',
    'Server: ${server ?? 'unknown'}',
    if (system != null) 'System: $system',
    if (device != null) 'Device: $device',
  ].join('\n');
}

final FutureProvider<AppInfo> appInfoProvider = FutureProvider.autoDispose((
  ref,
) async {
  final package = await PackageInfo.fromPlatform();
  String? system;
  String? device;
  final plugin = DeviceInfoPlugin();
  // The device is a detail: without it the versions still show.
  try {
    if (Platform.isAndroid) {
      final info = await plugin.androidInfo;
      system = 'Android ${info.version.release} (API ${info.version.sdkInt})';
      device = '${info.manufacturer} ${info.model}';
    } else if (Platform.isIOS) {
      final info = await plugin.iosInfo;
      system = '${info.systemName} ${info.systemVersion}';
      device = info.utsname.machine;
    }
  } on PlatformException {
    // Stays unknown.
  }
  return AppInfo(
    version: '${package.version} (${package.buildNumber})',
    variant: Platform.isAndroid ? appFlavor : null,
    system: system,
    device: device,
  );
});

/// The server's version; `null` without a server, offline, signed out or
/// with an older server that does not tell.
final FutureProvider<String?> serverVersionProvider =
    FutureProvider.autoDispose((ref) async {
      try {
        final response = await ref
            .watch(apiProvider)
            .getServerApi()
            .getServerInfo();
        return response.requireData.version;
      } on Exception {
        return null;
      }
    });
