import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:schplitt/core/db/app_database.dart';
import 'package:schplitt/core/format/dates.dart';
import 'package:schplitt/core/format/money.dart';
import 'package:schplitt/features/balances/domain/balances.dart';
import 'package:schplitt/features/entries/data/entry_writer.dart';
import 'package:schplitt/features/entries/domain/permissions.dart';
import 'package:schplitt/features/entries/domain/rates.dart';
import 'package:schplitt/features/entries/presentation/form_parts.dart';
import 'package:schplitt/features/entries/presentation/labels.dart';
import 'package:schplitt/features/entries/presentation/rate_section.dart';
import 'package:schplitt/l10n/app_localizations.dart';

/// Records money one member gave another, or shows [payment] to change
/// or delete it (ADR 0005). Saving works offline (ADR 0005).
class PaymentForm extends ConsumerStatefulWidget {
  const PaymentForm({
    required this.data,
    this.payment,
    this.suggestion,
    this.header,
    super.key,
  });

  final EntryFormData data;
  final PaymentRow? payment;

  /// For a new payment: a suggested transfer to fill in, in the base
  /// currency.
  final Transfer? suggestion;

  /// Above the fields ([EntryFormScaffold.header]).
  final Widget? header;

  @override
  ConsumerState<PaymentForm> createState() => _PaymentFormState();
}

class _PaymentFormState extends ConsumerState<PaymentForm>
    with EntryFormWriting<PaymentForm> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _amount;
  late final TextEditingController _note;
  late String _currency;
  late String _date;
  late String _fromId;
  String? _toId;
  late final RateController _rate;
  late final List<MemberRow> _members;
  late final bool _editable;
  late final String _locale;
  bool _started = false;
  bool _submitted = false;

  GroupRow get _group => widget.data.group;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    _locale = Localizations.localeOf(context).toLanguageTag();
    final data = widget.data;
    final payment = widget.payment;
    _editable = payment == null || canChangePayment(_group, payment);
    // Members who left can still pay or be paid, to settle their balance.
    _members = [...data.current, ...data.members.where((m) => m.removed)];
    _currency = payment?.currency ?? _group.baseCurrency;
    _amount = TextEditingController(
      text: payment == null
          ? switch (widget.suggestion) {
              final s? => amountInput(
                s.amount,
                decimalsOf(data.minorUnits, _currency),
                _locale,
              ),
              null => '',
            }
          : amountInput(
              payment.amount,
              decimalsOf(data.minorUnits, _currency),
              _locale,
            ),
    );
    _note = TextEditingController(text: payment?.note ?? '');
    _date = payment?.paidOn ?? today();
    final suggestion = payment == null ? widget.suggestion : null;
    _fromId = payment?.fromMemberId ?? suggestion?.from ?? _group.me;
    _toId =
        payment?.toMemberId ??
        suggestion?.to ??
        _members.where((m) => m.id != _group.me).firstOrNull?.id;
    _rate = RateController(
      to: _group.baseCurrency,
      lookup: ref.read(ecbRatesProvider).lookup,
      estimateOf: ref.read(entryWriterProvider).estimate,
      locale: _locale,
      stored: payment == null
          ? null
          : storedRate(
              payment.currency,
              payment.paidOn,
              payment.exchangeRate,
              payment.rateSource,
            ),
    )..addListener(_changed);
    _rate.update(_currency, _date);
  }

  void _changed() => setState(() {});

  @override
  void dispose() {
    _amount.dispose();
    _note.dispose();
    _rate
      ..removeListener(_changed)
      ..dispose();
    super.dispose();
  }

  int get _decimals => decimalsOf(widget.data.minorUnits, _currency);
  int? get _parsedAmount => parseAmount(_amount.text, _decimals, _locale);

  Future<void> _save() async {
    setState(() {
      _submitted = true;
      error = null;
    });
    final valid = _formKey.currentState!.validate();
    final amount = _parsedAmount;
    final rate = _rate.choice;
    final toId = _toId;
    if (rate is RateMissing) showRateMissing(_rate);
    if (!valid ||
        amount == null ||
        toId == null ||
        toId == _fromId ||
        rate is! RateReady ||
        saving) {
      return;
    }
    final note = _note.text.trim();
    final draft = PaymentDraft(
      fromMemberId: _fromId,
      toMemberId: toId,
      amount: amount,
      currency: _currency,
      rate: rate,
      paidOn: _date,
      note: note.isEmpty ? null : note,
    );
    await write(
      () => ref
          .read(entryWriterProvider)
          .savePayment(
            _group,
            draft,
            minorUnits: widget.data.minorUnits,
            existing: widget.payment,
          ),
    );
  }

  Future<void> _delete() async {
    final l10n = AppLocalizations.of(context);
    final payment = widget.payment!;
    if (!await confirmDelete(context, l10n.paymentDeleteConfirm)) return;
    await write(
      () => ref.read(entryWriterProvider).deletePayment(_group, payment),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final data = widget.data;
    final names = MemberNames(l10n, data.members, me: _group.me);
    final enabled = _editable && !saving;
    final payment = widget.payment;
    final sameMember = _submitted && (_toId == null || _toId == _fromId);

    DropdownButtonFormField<String> memberField({
      required String label,
      required String? value,
      required ValueChanged<String> onChanged,
    }) => DropdownButtonFormField<String>(
      isExpanded: true,
      initialValue: value,
      decoration: InputDecoration(labelText: label),
      onChanged: enabled
          ? (id) => setState(() {
              if (id != null) onChanged(id);
            })
          : null,
      items: [
        for (final member in _members)
          DropdownMenuItem(
            value: member.id,
            child: Text(names.who(member.id), overflow: TextOverflow.ellipsis),
          ),
      ],
    );

    return Form(
      key: _formKey,
      autovalidateMode: _submitted
          ? AutovalidateMode.onUserInteraction
          : AutovalidateMode.disabled,
      child: EntryFormScaffold(
        header: widget.header,
        title: payment == null
            ? l10n.paymentCreateTitle
            : _editable
            ? l10n.paymentEditTitle
            : l10n.paymentViewTitle,
        onSave: _editable && !saving ? _save : null,
        onDelete: payment != null && _editable && !saving ? _delete : null,
        children: [
          if (!_editable)
            FormNote(l10n.paymentReadOnly)
          else if (payment == null)
            Text(
              widget.suggestion == null
                  ? l10n.paymentDescription
                  : l10n.transferRecordDescription,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          const SizedBox(height: 16),
          memberField(
            label: l10n.paymentFrom,
            value: _fromId,
            onChanged: (id) => _fromId = id,
          ),
          const SizedBox(height: 16),
          memberField(
            label: l10n.paymentTo,
            value: _toId,
            onChanged: (id) => _toId = id,
          ),
          if (sameMember) ...[
            const SizedBox(height: 8),
            Text(
              l10n.paymentSameMember,
              style: TextStyle(color: theme.colorScheme.error),
            ),
          ],
          const SizedBox(height: 16),
          AmountFields(
            controller: _amount,
            currency: _currency,
            currencies: [...data.minorUnits.keys]..sort(),
            enabled: enabled,
            onAmountChanged: () => setState(() {}),
            onCurrencyChanged: (code) {
              _currency = code;
              _rate.update(_currency, _date);
              setState(() {});
            },
            validator: (_) => _parsedAmount == null ? l10n.amountInvalid : null,
          ),
          const SizedBox(height: 12),
          RateSection(
            controller: _rate,
            amount: _parsedAmount,
            minorUnits: data.minorUnits,
            enabled: enabled,
          ),
          const SizedBox(height: 16),
          DateField(
            label: l10n.date,
            day: _date,
            enabled: enabled,
            onChanged: (day) {
              _date = day;
              _rate.update(_currency, _date);
              setState(() {});
            },
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _note,
            enabled: enabled,
            minLines: 2,
            maxLines: 6,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(labelText: l10n.note),
            validator: (value) => (value ?? '').trim().runes.length > noteMax
                ? l10n.noteTooLong
                : null,
          ),
          if (payment?.createdBy case final createdBy?) ...[
            const SizedBox(height: 16),
            Text(
              l10n.entryCreatedBy(names.name(createdBy)),
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
          if (error case final error?) ...[
            const SizedBox(height: 16),
            Text(error, style: TextStyle(color: theme.colorScheme.error)),
          ],
        ],
      ),
    );
  }
}
