import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:schplitt/core/api/api_client.dart';
import 'package:schplitt/features/payee/presentation/payee_options.dart';

import '../../helpers/fake_http.dart';
import '../../helpers/pump_app.dart';
import '../../helpers/sync_fixtures.dart';

void main() {
  Future<FakeHttp> pump(
    WidgetTester tester,
    ResponseBody Function(RequestOptions) answer,
  ) async {
    final http = FakeHttp(answer);
    await tester.pumpApp(
      // In the app it sits in the balances tab's Scaffold, for its snack
      // bars.
      Scaffold(
        body: PayeeOptions(
          groupId: groupId,
          memberId: bruno,
          name: 'Bruno',
          amount: '45,50',
          amountText: '45,50 €',
        ),
      ),
      overrides: [apiProvider.overrideWithValue(fakeApi(http))],
    );
    await tester.pumpAndSettle();
    return http;
  }

  testWidgets('shows where to pay and copies what is needed', (tester) async {
    final copied = <String>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copied.add((call.arguments as Map)['text'] as String);
        }
        return null;
      },
    );
    final http = await pump(
      tester,
      (_) => jsonResponse({
        'paypalMe': 'BrunoB',
        'paypalMeLink': 'https://paypal.me/BrunoB',
        'iban': 'DE89370400440532013000',
        'accountHolder': 'Bruno Beispiel',
        'wero': null,
      }),
    );

    expect(
      http.requests.single.path,
      '/api/v1/groups/$groupId/members/$bruno/payment-details',
    );
    expect(find.text('So möchte Bruno das Geld bekommen'), findsOne);
    expect(find.text('IBAN: DE89 3704 0044 0532 0130 00'), findsOne);
    expect(find.text('Kontoinhaber: Bruno Beispiel'), findsOne);
    expect(find.text('Mit PayPal zahlen'), findsOne);
    expect(find.text('Wero-Kontakt kopieren'), findsNothing);

    await tester.tap(find.text('IBAN kopieren'));
    await tester.tap(find.text('Betrag kopieren (45,50 €)'));
    await tester.pump();
    expect(copied, ['DE89370400440532013000', '45,50']);
  });

  testWidgets('shows nothing without details', (tester) async {
    await pump(tester, (_) => jsonResponse({'status': 404}, status: 404));
    expect(find.textContaining('So möchte'), findsNothing);
    expect(find.textContaining('Verbindung'), findsNothing);
  });

  testWidgets('says that it needs a connection', (tester) async {
    await pump(
      tester,
      (options) => throw DioException.connectionError(
        requestOptions: options,
        reason: 'offline',
      ),
    );
    expect(
      find.text('Zahlungsinfos lassen sich nur mit Verbindung laden.'),
      findsOne,
    );
  });
}
