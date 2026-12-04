import 'dart:async';

import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:schplitt/core/format/dates.dart';
import 'package:schplitt/core/format/money.dart';
import 'package:schplitt/core/theme/schplitt_colors.dart';
import 'package:schplitt/features/entries/domain/conversion.dart';
import 'package:schplitt/features/entries/domain/rates.dart';
import 'package:schplitt/l10n/app_localizations.dart';

/// Finds the rate for a form's currency and day: asks the server for the
/// ECB rate and looks up an estimate for offline (ADR 0005), dropping
/// answers that come in after the choice changed.
class RateController extends ChangeNotifier {
  RateController({
    required this.to,
    required this.lookup,
    required this.estimateOf,
    required String locale,
    this.stored,
  }) : manual = stored?.origin == RateOrigin.manual,
       text = TextEditingController(
         text: stored?.origin == RateOrigin.manual
             ? rateInput(stored!.rate, locale)
             : '',
       );

  /// The group's base currency.
  final String to;

  /// The rate of the entry being edited.
  final StoredRate? stored;
  final Future<EcbLookup> Function(String from, String to, String date) lookup;
  final Future<RateEstimate?> Function(String from, String to) estimateOf;
  final TextEditingController text;

  bool manual;
  EcbLookup ecb = const EcbIdle();
  RateEstimate? estimate;

  String? _from;
  String? _date;
  bool _disposed = false;

  String get from => _from ?? to;

  /// The stored rate if it still applies: from the ECB, same currency and
  /// day.
  StoredRate? get keptStored =>
      keepsStored(stored, from, _date ?? '') ? stored : null;

  /// Follows the form's currency and day.
  void update(String from, String date) {
    if (from == _from && date == _date) return;
    final currencyChanged = from != _from;
    // A rate typed for one currency is no rate for another.
    if (currencyChanged && _from != null) {
      manual = false;
      text.clear();
    }
    _from = from;
    _date = date;
    if (from == to) {
      ecb = const EcbIdle();
      estimate = null;
      _notify();
      return;
    }
    if (currencyChanged) {
      estimate = null;
      unawaited(
        estimateOf(from, to).then((found) {
          if (_from != from) return;
          estimate = found;
          _notify();
          // Without an estimate the user types a rate instead.
        }, onError: (Object _) {}),
      );
    }
    if (keptStored != null) {
      ecb = const EcbIdle();
    } else {
      ecb = const EcbLoading();
      unawaited(
        lookup(from, to, date).then(
          (found) {
            if (_from != from || _date != date) return;
            ecb = found;
            _notify();
          },
          onError: (Object _) {
            if (_from != from || _date != date) return;
            ecb = const EcbFailed();
            _notify();
          },
        ),
      );
    }
    _notify();
  }

  void setManual({required bool manual}) {
    this.manual = manual;
    _notify();
  }

  /// The typed rate changed; the preview follows it.
  void textChanged() => _notify();

  /// Whether the user has to type the rate.
  bool get typed => needsTypedRate(
    from: from,
    date: _date ?? '',
    manual: manual,
    ecb: ecb,
    stored: stored,
    estimate: estimate,
  );

  RateChoice get choice => chooseRate(
    from: from,
    to: to,
    date: _date ?? '',
    manual: manual,
    text: text.text,
    ecb: ecb,
    stored: stored,
    estimate: estimate,
  );

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    text.dispose();
    super.dispose();
  }
}

/// The rate of a foreign currency: the ECB's, an estimate offline, or one
/// the user types. Nothing in the base currency.
class RateSection extends StatelessWidget {
  const RateSection({
    required this.controller,
    required this.amount,
    required this.minorUnits,
    required this.enabled,
    super.key,
  });

  final RateController controller;

  /// The entry's amount in minor units, if valid, for the preview.
  final int? amount;
  final Map<String, int> minorUnits;
  final bool enabled;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) => controller.from == controller.to
        ? const SizedBox.shrink()
        : _build(context),
  );

  Widget _build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.extension<SchplittColors>()!;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final c = controller;
    final (from, to) = (c.from, c.to);
    String day(String iso) => DateFormat.yMd(locale).format(parseDay(iso));
    String rate(String rate) => rateInput(rate, locale);

    final typed = c.typed;
    final info = switch ((c.ecb, c.keptStored, c.estimate)) {
      _ when typed && c.manual => null,
      (EcbNone(), _, _) when typed => l10n.rateUnavailable,
      _ when typed => l10n.rateFailed,
      (_, final stored?, _) => l10n.rateStored(from, rate(stored.rate), to),
      (EcbFound(rate: final found, :final publishedOn), _, _) => l10n.rateEcb(
        day(publishedOn),
        from,
        rate(found),
        to,
      ),
      (EcbFailed() || EcbIdle(), _, final estimate?) => l10n.rateEstimate(
        day(estimate.date),
        from,
        rate(estimate.rate),
        to,
      ),
      _ => l10n.rateLoading,
    };
    final converted = switch ((c.choice, amount)) {
      (RateReady(rate: final rate?, :final origin), final amount?) => (
        formatMoney(
          convert(
            amount,
            rate,
            decimalsOf(minorUnits, from),
            decimalsOf(minorUnits, to),
          ),
          to,
          decimalsOf(minorUnits, to),
          locale,
        ),
        origin == RateOrigin.estimate,
      ),
      _ => null,
    };

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 8, 4),
      decoration: BoxDecoration(
        color: colors.sunken,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (info != null)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Text(
                info,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colors.muted,
                ),
              ),
            ),
          if (typed) ...[
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: TextFormField(
                controller: c.text,
                enabled: enabled,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: InputDecoration(
                  labelText: l10n.rateLabel(from, to),
                  errorMaxLines: 3,
                ),
                onChanged: (_) => c.textChanged(),
                validator: (value) =>
                    parseRate(value ?? '') == null ? l10n.rateInvalid : null,
              ),
            ),
          ],
          if (converted case (final money, final estimated)) ...[
            const SizedBox(height: 8),
            Text(
              estimated
                  ? l10n.rateConvertedEstimate(money)
                  : l10n.rateConverted(money),
            ),
          ],
          SwitchListTile(
            contentPadding: const EdgeInsets.only(right: 8),
            title: Text(l10n.rateManual),
            value: c.manual,
            onChanged: enabled ? (on) => c.setManual(manual: on) : null,
          ),
        ],
      ),
    );
  }
}
