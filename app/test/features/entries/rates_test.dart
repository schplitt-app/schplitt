import 'package:flutter_test/flutter_test.dart';
import 'package:schplitt/features/entries/domain/rates.dart';

void main() {
  RateChoice choose({
    String from = 'CHF',
    String date = '2026-11-14',
    bool manual = false,
    String text = '',
    EcbLookup ecb = const EcbIdle(),
    StoredRate? stored,
    RateEstimate? estimate,
  }) => chooseRate(
    from: from,
    to: 'EUR',
    date: date,
    manual: manual,
    text: text,
    ecb: ecb,
    stored: stored,
    estimate: estimate,
  );

  Matcher ready({String? send, String? rate, RateOrigin? origin}) =>
      isA<RateReady>()
          .having((r) => r.send, 'send', send)
          .having((r) => r.rate, 'rate', rate)
          .having((r) => r.origin, 'origin', origin);

  const estimate = (rate: '1.05', date: '2026-11-01');
  const storedEcb = (
    currency: 'CHF',
    date: '2026-11-14',
    rate: '1.0712',
    origin: RateOrigin.ecb,
  );

  test('the base currency needs no rate', () {
    expect(choose(from: 'EUR'), ready());
  });

  test('a typed rate is sent as typed', () {
    expect(
      choose(manual: true, text: '1,1', ecb: const EcbNone()),
      ready(send: '1.1', rate: '1.1', origin: RateOrigin.manual),
    );
    expect(choose(manual: true, text: 'x'), isA<RateMissing>());
  });

  test('the ECB rate found is left to the server to set', () {
    expect(
      choose(
        ecb: const EcbFound(rate: '1.07', publishedOn: '2026-11-13'),
        estimate: estimate,
      ),
      ready(rate: '1.07', origin: RateOrigin.ecb),
    );
  });

  test('offline, a known ECB rate estimates the amount', () {
    for (final ecb in [
      const EcbFailed(),
      const EcbLoading(),
      const EcbIdle(),
    ]) {
      expect(
        choose(ecb: ecb, estimate: estimate),
        ready(rate: '1.05', origin: RateOrigin.estimate),
      );
    }
    expect(choose(ecb: const EcbFailed()), isA<RateMissing>());
    expect(choose(ecb: const EcbLoading()), isA<RateMissing>());
    bool typed(EcbLookup ecb, {RateEstimate? estimate}) => needsTypedRate(
      from: 'CHF',
      date: '2026-11-14',
      manual: false,
      ecb: ecb,
      estimate: estimate,
    );
    expect(typed(const EcbFailed()), isTrue);
    expect(typed(const EcbFailed(), estimate: estimate), isFalse);
    expect(typed(const EcbLoading()), isFalse);
  });

  test('without an ECB rate on the server, the user types one', () {
    expect(
      choose(ecb: const EcbNone(), estimate: estimate),
      isA<RateMissing>(),
    );
    // Typed without turning on the switch: the form shows the field.
    expect(
      choose(ecb: const EcbNone(), text: '1,08'),
      ready(send: '1.08', rate: '1.08', origin: RateOrigin.manual),
    );
    expect(
      choose(ecb: const EcbFailed(), text: '1,08'),
      ready(send: '1.08', rate: '1.08', origin: RateOrigin.manual),
    );
  });

  test('an edited entry keeps its ECB rate while currency and day stay', () {
    expect(
      choose(ecb: const EcbFailed(), stored: storedEcb),
      ready(send: '1.0712', rate: '1.0712', origin: RateOrigin.ecb),
    );
    expect(
      choose(date: '2026-11-15', ecb: const EcbFailed(), stored: storedEcb),
      isA<RateMissing>(),
    );
    expect(keepsStored(storedEcb, 'CHF', '2026-11-14'), isTrue);
    expect(keepsStored(storedEcb, 'USD', '2026-11-14'), isFalse);
  });

  test('an estimate stored before is estimated anew', () {
    const stored = (
      currency: 'CHF',
      date: '2026-11-14',
      rate: '1.05',
      origin: RateOrigin.estimate,
    );
    expect(
      choose(ecb: const EcbFailed(), stored: stored, estimate: estimate),
      ready(rate: '1.05', origin: RateOrigin.estimate),
    );
    expect(storedRate('CHF', '2026-11-14', '1.05', 'estimate'), stored);
    expect(storedRate('EUR', '2026-11-14', null, null), isNull);
  });
}
