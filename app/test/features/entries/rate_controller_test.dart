import 'package:flutter_test/flutter_test.dart';
import 'package:schplitt/features/entries/domain/rates.dart';
import 'package:schplitt/features/entries/presentation/rate_section.dart';

void main() {
  RateController controller({
    Future<EcbLookup> Function()? lookup,
    StoredRate? stored,
  }) => RateController(
    to: 'EUR',
    lookup: (_, _, _) => lookup?.call() ?? Future.value(const EcbFailed()),
    estimateOf: (_, _) async => null,
    locale: 'de',
    stored: stored,
  );

  test('a rate typed for one currency is dropped for another', () async {
    final rate = controller(
      stored: (
        currency: 'CHF',
        date: '2026-11-14',
        rate: '1.0712',
        origin: RateOrigin.manual,
      ),
    )..update('CHF', '2026-11-14');
    addTearDown(rate.dispose);
    expect(rate.manual, isTrue);
    expect(rate.text.text, '1,0712');

    rate.update('USD', '2026-11-14');
    await pumpEventQueue();

    expect(rate.manual, isFalse);
    expect(rate.text.text, isEmpty);
    expect(rate.choice, isA<RateMissing>());
  });

  test('a lookup that throws counts as failed', () async {
    final rate = controller(lookup: () => Future.error(StateError('no body')))
      ..update('CHF', '2026-11-14');
    addTearDown(rate.dispose);
    expect(rate.ecb, isA<EcbLoading>());

    await pumpEventQueue();

    expect(rate.ecb, isA<EcbFailed>());
    expect(rate.typed, isTrue);
  });

  test('a rate typed into the field counts without the switch', () async {
    final rate = controller()..update('CHF', '2026-11-14');
    addTearDown(rate.dispose);
    await pumpEventQueue();

    rate.text.text = '1,08';
    expect(rate.choice, isA<RateReady>().having((r) => r.send, 'send', '1.08'));
  });
}
