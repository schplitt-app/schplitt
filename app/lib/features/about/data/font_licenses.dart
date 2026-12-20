import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// The fonts the app ships (`pubspec.yaml`) and where their licence is.
/// The OFL asks for its text to go along with them.
const _fonts = {
  'Bricolage Grotesque': 'assets/licenses/BricolageGrotesque.txt',
  'Noto Sans': 'assets/licenses/NotoSans.txt',
};

/// Adds the fonts to the licence page, which knows only the packages.
void registerFontLicenses() => LicenseRegistry.addLicense(() async* {
  for (final MapEntry(key: font, value: asset) in _fonts.entries) {
    yield LicenseEntryWithLineBreaks([
      font,
    ], await rootBundle.loadString(asset));
  }
});
