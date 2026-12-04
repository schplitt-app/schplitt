// Which rate an expense or payment in a foreign currency gets (ADR 0003,
// ADR 0005): one typed by the user, the ECB rate the server has, or
// offline an estimate the server replaces when the change arrives.

import 'package:flutter/foundation.dart';
import 'package:schplitt/core/format/money.dart';

/// Where a stored rate comes from: the server's `RateSource`, plus
/// [estimate] for a change not yet sent whose rate the server will set.
enum RateOrigin {
  ecb,
  manual,
  estimate;

  static RateOrigin? fromName(String? name) {
    for (final origin in values) {
      if (origin.name == name) return origin;
    }
    return null;
  }
}

/// The rate an entry being edited had when the form opened.
typedef StoredRate = ({
  String currency,
  String date,
  String rate,
  RateOrigin origin,
});

/// The rate an entry was stored with, if it is in a foreign currency.
StoredRate? storedRate(
  String currency,
  String date,
  String? rate,
  String? source,
) => switch ((rate, RateOrigin.fromName(source))) {
  (final rate?, final origin?) => (
    currency: currency,
    date: date,
    rate: rate,
    origin: origin,
  ),
  _ => null,
};

/// An ECB rate known from a stored entry: `rate` for the day `date`.
typedef RateEstimate = ({String rate, String date});

/// What the server says about the ECB rate for the entry's currency and
/// day.
@immutable
sealed class EcbLookup {
  const EcbLookup();
}

/// Not asked: same currency, or no valid day.
class EcbIdle extends EcbLookup {
  const EcbIdle();
}

class EcbLoading extends EcbLookup {
  const EcbLoading();
}

class EcbFound extends EcbLookup {
  const EcbFound({required this.rate, required this.publishedOn});

  final String rate;

  /// The day the ECB published it, which may be before the entry's.
  final String publishedOn;
}

/// The server has no ECB rate near that day; the user has to type one.
class EcbNone extends EcbLookup {
  const EcbNone();
}

/// No answer, typically offline.
class EcbFailed extends EcbLookup {
  const EcbFailed();
}

/// The rate to send and to store here, or that one is still missing.
@immutable
sealed class RateChoice {
  const RateChoice();
}

class RateReady extends RateChoice {
  const RateReady({this.send, this.rate, this.origin});

  /// The `exchangeRate` of the request; `null` lets the server take the
  /// ECB rate of the day, or means the base currency.
  final String? send;

  /// The rate the app converts with until the server's answer arrives;
  /// `null` in the base currency.
  final String? rate;
  final RateOrigin? origin;
}

class RateMissing extends RateChoice {
  const RateMissing();
}

/// Whether [stored] still applies: same currency and day, and from the
/// ECB. The server keeps such a rate when it comes back (ADR 0003).
bool keepsStored(StoredRate? stored, String currency, String date) =>
    stored != null &&
    stored.origin == RateOrigin.ecb &&
    stored.currency == currency &&
    stored.date == date;

/// Whether the user has to type a rate for [from] on [date]: they chose
/// to ([manual]), the server has no ECB rate, or the app could not ask
/// and knows no rate of its own (no [estimate], no stored ECB rate that
/// still applies).
bool needsTypedRate({
  required String from,
  required String date,
  required bool manual,
  required EcbLookup ecb,
  StoredRate? stored,
  RateEstimate? estimate,
}) {
  if (manual || ecb is EcbNone) return true;
  final known = estimate != null || keepsStored(stored, from, date);
  return !known && (ecb is EcbFailed || ecb is EcbIdle);
}

/// The rate for an entry of [from] on [date] in a group settling in [to].
///
/// - The base currency needs none.
/// - A typed rate is sent as it is, whenever one is needed
///   ([needsTypedRate]).
/// - An edited entry keeps its ECB rate while currency and day stay.
/// - Otherwise the server takes the ECB rate of the day: the one [ecb]
///   found, or offline the [estimate], which the app stores marked as
///   such until the server's answer replaces it.
RateChoice chooseRate({
  required String from,
  required String to,
  required String date,
  required bool manual,
  required String text,
  required EcbLookup ecb,
  StoredRate? stored,
  RateEstimate? estimate,
}) {
  if (from == to) return const RateReady();
  final typed = needsTypedRate(
    from: from,
    date: date,
    manual: manual,
    ecb: ecb,
    stored: stored,
    estimate: estimate,
  );
  if (typed) {
    final rate = parseRate(text);
    return rate == null
        ? const RateMissing()
        : RateReady(send: rate, rate: rate, origin: RateOrigin.manual);
  }
  if (keepsStored(stored, from, date)) {
    return RateReady(
      send: stored!.rate,
      rate: stored.rate,
      origin: RateOrigin.ecb,
    );
  }
  return switch ((ecb, estimate)) {
    (EcbFound(:final rate), _) => RateReady(rate: rate, origin: RateOrigin.ecb),
    (_, (:final rate, date: _)) => RateReady(
      rate: rate,
      origin: RateOrigin.estimate,
    ),
    // Still loading, without an estimate.
    _ => const RateMissing(),
  };
}
