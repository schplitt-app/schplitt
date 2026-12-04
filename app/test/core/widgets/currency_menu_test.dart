import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:schplitt/core/widgets/currency_menu.dart';

import '../../helpers/pump_app.dart';

void main() {
  testWidgets('selects the code on focus, so typing replaces it', (
    tester,
  ) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    await tester.pumpApp(
      Scaffold(
        body: CurrencyMenu(
          controller: controller,
          currency: 'EUR',
          codes: const ['CHF', 'EUR', 'JPY'],
          label: 'Währung',
          onSelected: (_) {},
        ),
      ),
    );
    expect(controller.text, 'EUR');

    await tester.tap(find.byType(TextField));
    await tester.pumpAndSettle();

    expect(
      controller.selection,
      const TextSelection(baseOffset: 0, extentOffset: 3),
    );
  });

  test('a typed code counts if the list has it', () {
    const codes = ['CHF', 'EUR'];
    expect(currencyCodeIn(' chf ', codes), 'CHF');
    expect(currencyCodeIn('EURCHF', codes), isNull);
    expect(currencyCodeIn('', codes), isNull);
  });
}
