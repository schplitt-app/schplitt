import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:schplitt/features/legal/data/legal_links.dart';
import 'package:schplitt/features/legal/presentation/legal_links_view.dart';
import 'package:schplitt_api/schplitt_api.dart';

import '../../helpers/pump_app.dart';

void main() {
  group('LegalLinks.from', () {
    test('keeps absolute http(s) addresses', () {
      final links = LegalLinks.from(
        LegalLinksResponse(
          (b) => b
            ..privacyPolicyUrl = 'https://schplitt.example/datenschutz'
            ..legalNoticeUrl = 'http://schplitt.example/impressum',
        ),
      );

      expect(
        links.privacyPolicy,
        Uri.parse('https://schplitt.example/datenschutz'),
      );
      expect(links.legalNotice, Uri.parse('http://schplitt.example/impressum'));
    });

    test('drops what a browser could not open', () {
      final links = LegalLinks.from(
        LegalLinksResponse(
          (b) => b
            ..privacyPolicyUrl = '/datenschutz'
            ..legalNoticeUrl = 'javascript:alert(1)',
        ),
      );

      expect(links.isEmpty, isTrue);
      expect(LegalLinks.from(LegalLinksResponse()).isEmpty, isTrue);
    });
  });

  group('LegalLinksCard', () {
    testWidgets('lists the pages the server names', (tester) async {
      await tester.pumpApp(
        const Scaffold(body: LegalLinksCard()),
        overrides: [
          legalLinksProvider.overrideWith(
            (ref) => LegalLinks(
              privacyPolicy: Uri.parse('https://schplitt.example/datenschutz'),
            ),
          ),
        ],
      );
      await tester.pump();

      expect(find.text('Datenschutz'), findsOneWidget);
      expect(find.text('Impressum'), findsNothing);
    });

    testWidgets('shows nothing when the server names no page', (tester) async {
      await tester.pumpApp(
        const Scaffold(body: LegalLinksCard()),
        overrides: [
          legalLinksProvider.overrideWith((ref) => const LegalLinks()),
        ],
      );
      await tester.pump();

      expect(find.byType(Card), findsNothing);
    });
  });

  testWidgets('LegalLinksRow offers both pages on the sign-in page', (
    tester,
  ) async {
    await tester.pumpApp(
      const Scaffold(body: LegalLinksRow()),
      overrides: [
        legalLinksProvider.overrideWith(
          (ref) => LegalLinks(
            privacyPolicy: Uri.parse('https://schplitt.example/datenschutz'),
            legalNotice: Uri.parse('https://schplitt.example/impressum'),
          ),
        ),
      ],
    );
    await tester.pump();

    expect(find.widgetWithText(TextButton, 'Datenschutz'), findsOneWidget);
    expect(find.widgetWithText(TextButton, 'Impressum'), findsOneWidget);
  });
}
