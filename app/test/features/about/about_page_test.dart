import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:schplitt/features/about/data/app_info.dart';
import 'package:schplitt/features/about/data/font_licenses.dart';
import 'package:schplitt/features/about/presentation/about_page.dart';
import 'package:schplitt/features/legal/data/legal_links.dart';

import '../../helpers/pump_app.dart';

const _info = AppInfo(
  version: '0.1.0 (40000008)',
  variant: 'foss',
  system: 'Android 16 (API 36)',
  device: 'OnePlus CPH2415',
);

void main() {
  Future<void> pump(WidgetTester tester, {String? server}) async {
    await tester.pumpApp(
      const AboutPage(),
      overrides: [
        appInfoProvider.overrideWith((ref) => _info),
        serverVersionProvider.overrideWith((ref) => server),
        legalLinksProvider.overrideWith(
          (ref) => LegalLinks(
            privacyPolicy: Uri.parse('https://schplitt.example/datenschutz'),
          ),
        ),
      ],
    );
    await tester.pumpAndSettle();
  }

  testWidgets('copies what a bug report needs', (tester) async {
    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copied = (call.arguments as Map<Object?, Object?>)['text'] as String?;
        }
        return null;
      },
    );
    await pump(tester, server: '1.2.3');
    expect(find.text('1.2.3'), findsOneWidget);
    expect(find.text('Datenschutz'), findsOneWidget);

    await tester.tap(find.text('Angaben kopieren'));
    await tester.pump();

    expect(
      copied,
      'Schplitt app: 0.1.0 (40000008)\n'
      'Variant: foss\n'
      'Server: 1.2.3\n'
      'System: Android 16 (API 36)\n'
      'Device: OnePlus CPH2415',
    );
    expect(find.text('Angaben kopiert'), findsOneWidget);
  });

  testWidgets('says so if the server does not tell its version', (
    tester,
  ) async {
    await pump(tester);

    expect(find.text('unbekannt'), findsOneWidget);
  });

  testWidgets('copies while the server has not answered', (tester) async {
    await tester.pumpApp(
      const AboutPage(),
      overrides: [
        appInfoProvider.overrideWith((ref) => _info),
        serverVersionProvider.overrideWith(
          (ref) => Completer<String?>().future,
        ),
        legalLinksProvider.overrideWith((ref) => const LegalLinks()),
      ],
    );
    await tester.pump();

    await tester.tap(find.text('Angaben kopieren'));
    await tester.pump();

    expect(find.text('Angaben kopiert'), findsOneWidget);
  });

  testWidgets('the licence page knows the fonts', (tester) async {
    registerFontLicenses();
    final entries = await tester.runAsync(
      () => LicenseRegistry.licenses.toList(),
    );

    for (final font in ['Bricolage Grotesque', 'Noto Sans']) {
      final entry = entries!.singleWhere((e) => e.packages.contains(font));
      expect(
        entry.paragraphs.map((p) => p.text).join('\n'),
        contains('SIL OPEN FONT LICENSE'),
      );
    }
  });
}
