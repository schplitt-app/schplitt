import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:schplitt/core/db/app_database.dart';
import 'package:schplitt/core/format/dates.dart';
import 'package:schplitt/core/format/money.dart';
import 'package:schplitt/features/entries/data/entries_repository.dart';
import 'package:schplitt/features/entries/data/entry_writer.dart';
import 'package:schplitt/features/entries/domain/permissions.dart';
import 'package:schplitt/features/entries/domain/rates.dart';
import 'package:schplitt/features/entries/domain/split.dart';
import 'package:schplitt/features/entries/presentation/form_parts.dart';
import 'package:schplitt/features/entries/presentation/labels.dart';
import 'package:schplitt/features/entries/presentation/rate_section.dart';
import 'package:schplitt/features/entries/presentation/split_editor.dart';
import 'package:schplitt/features/receipts/data/receipts_repository.dart';
import 'package:schplitt/features/receipts/presentation/receipt_section.dart';
import 'package:schplitt/l10n/app_localizations.dart';

/// Records a new expense, or shows [entry] to change or delete it. Saving
/// works offline (ADR 0005).
class ExpenseForm extends ConsumerStatefulWidget {
  const ExpenseForm({required this.data, this.entry, this.header, super.key});

  final EntryFormData data;
  final ExpenseEntry? entry;

  /// Above the fields ([EntryFormScaffold.header]).
  final Widget? header;

  @override
  ConsumerState<ExpenseForm> createState() => _ExpenseFormState();
}

/// Titles have 1 to 200 characters (ADR 0005).
const titleMax = 200;

class _ExpenseFormState extends ConsumerState<ExpenseForm>
    with EntryFormWriting<ExpenseForm> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _title;
  late final TextEditingController _amount;
  late final TextEditingController _note;
  late String _currency;
  late String _date;
  String? _categoryId;
  late String _payerId;

  /// Whether several members paid; [_payers] then holds their amounts
  /// (ADR 0005).
  late bool _several;
  late final SplitInput _payers;
  late final SplitInput _split;
  late final RateController _rate;
  late final List<MemberRow> _members;
  late final bool _editable;
  late final String _locale;
  bool _started = false;
  bool _submitted = false;

  /// Files picked for a new expense; queued once it is saved.
  final _receipts = ReceiptDraft();
  bool _saved = false;

  /// Kept for dispose, which must not use `ref`.
  late final ReceiptsRepository _receiptsRepository;

  ExpenseRow? get _expense => widget.entry?.expense;
  GroupRow get _group => widget.data.group;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    _receiptsRepository = ref.read(receiptsRepositoryProvider);
    _locale = Localizations.localeOf(context).toLanguageTag();
    final data = widget.data;
    final expense = _expense;
    final shares = {
      for (final share in widget.entry?.shares ?? const <ShareRow>[])
        share.memberId: share,
    };
    final paid = {
      for (final payer in widget.entry?.payers ?? const <PayerRow>[])
        payer.memberId: payer,
    };
    _editable = widget.entry == null || canChangeExpense(_group, widget.entry!);
    // Members who left stay in an expense they are in, but cannot join
    // another (ADR 0005).
    _members = [
      ...data.current,
      ...data.members.where(
        (m) =>
            m.removed &&
            expense != null &&
            (paid.containsKey(m.id) || shares.containsKey(m.id)),
      ),
    ];
    _currency = expense?.currency ?? _group.baseCurrency;
    final decimals = decimalsOf(data.minorUnits, _currency);
    _title = TextEditingController(text: expense?.title ?? '');
    _amount = TextEditingController(
      text: expense == null
          ? ''
          : amountInput(expense.amount, decimals, _locale),
    );
    _note = TextEditingController(text: expense?.note ?? '');
    _date = expense?.spentOn ?? today();
    _categoryId = expense?.categoryId;
    _several = paid.length > 1;
    _payerId = paid.length == 1 ? paid.keys.single : _group.me;
    _payers = SplitInput(
      members: [for (final m in _members) m.id],
      method: SplitKind.exact,
      sharing: _several ? paid.keys.toSet() : {_payerId},
      values: _several
          ? {
              for (final MapEntry(:key, :value) in paid.entries)
                key: amountInput(value.amount, decimals, _locale),
            }
          : const {},
    );
    final method = expense == null
        ? SplitKind.equal
        : SplitKind.values.byName(expense.splitMethod);
    _split = SplitInput(
      members: [for (final m in _members) m.id],
      method: method,
      sharing: expense == null
          ? {for (final m in data.current) m.id}
          : shares.keys.toSet(),
      values: expense == null || method == SplitKind.equal
          ? const {}
          : {
              for (final MapEntry(:key, :value) in shares.entries)
                key: valueInput(method, value.value, decimals, _locale),
            },
    );
    _rate = RateController(
      to: _group.baseCurrency,
      lookup: ref.read(ecbRatesProvider).lookup,
      estimateOf: ref.read(entryWriterProvider).estimate,
      locale: _locale,
      stored: expense == null
          ? null
          : storedRate(
              expense.currency,
              expense.spentOn,
              expense.exchangeRate,
              expense.rateSource,
            ),
    )..addListener(_changed);
    _rate.update(_currency, _date);
  }

  void _changed() => setState(() {});

  @override
  void dispose() {
    // Picked for a new expense that was not saved: their files go.
    if (!_saved && _receipts.picked.isNotEmpty) {
      unawaited(_receiptsRepository.forget(_receipts.picked));
    }
    _receipts.dispose();
    _title.dispose();
    _amount.dispose();
    _note.dispose();
    _payers.dispose();
    _split.dispose();
    _rate
      ..removeListener(_changed)
      ..dispose();
    super.dispose();
  }

  int get _decimals => decimalsOf(widget.data.minorUnits, _currency);

  /// The chosen category, or none once it is deleted, e.g. on another
  /// device while the form is open.
  String? get _category =>
      widget.data.categories.any((category) => category.id == _categoryId)
      ? _categoryId
      : null;
  int? get _parsedAmount => parseAmount(_amount.text, _decimals, _locale);

  /// Refills the payers' and the split's values and rebuilds after a
  /// change.
  void _update() {
    _payers.refill(_parsedAmount, _decimals, _locale);
    _split.refill(_parsedAmount, _decimals, _locale);
    setState(() {});
  }

  /// Several payers start from the one payer, who pays it all until
  /// others join, unless the several from before are still there:
  /// switching off and on again keeps them. Back to one, the first payer
  /// stays.
  void _switchPayers(bool several) {
    if (!several) {
      _payerId = _payers.participants.firstOrNull?.member ?? _payerId;
    } else if (_payers.sharing.length < 2 ||
        !_payers.sharing.contains(_payerId)) {
      for (final member in _payers.members) {
        _payers.toggle(member, on: member == _payerId);
      }
    }
    _several = several;
    _update();
  }

  /// Several payers are checked like an exact split of the amount.
  SplitPreview? get _payerPreview {
    if (!_several) return null;
    final amount = _parsedAmount;
    if (amount != null) {
      return previewSplit(
        SplitKind.exact,
        amount,
        _payers.participants,
        _decimals,
        _locale,
      );
    }
    return _payers.participants.isEmpty ? const NoParticipants() : null;
  }

  SplitPreview? get _preview {
    final amount = _parsedAmount;
    if (amount != null) {
      return previewSplit(
        _split.method,
        amount,
        _split.participants,
        _decimals,
        _locale,
      );
    }
    return _split.participants.isEmpty ? const NoParticipants() : null;
  }

  Future<void> _save() async {
    setState(() {
      _submitted = true;
      error = null;
    });
    final valid = _formKey.currentState!.validate();
    final amount = _parsedAmount;
    final preview = _preview;
    final payerPreview = _payerPreview;
    final rate = _rate.choice;
    if (rate is RateMissing) showRateMissing(_rate);
    if (!valid ||
        amount == null ||
        preview is! SplitOk ||
        (_several && payerPreview is! SplitOk) ||
        rate is! RateReady ||
        saving) {
      return;
    }
    final note = _note.text.trim();
    final draft = ExpenseDraft(
      title: _title.text.trim(),
      categoryId: _category,
      spentOn: _date,
      amount: amount,
      currency: _currency,
      rate: rate,
      payers: payerPreview is SplitOk
          ? payerPreview.shares
          : {_payerId: amount},
      method: _split.method,
      split: preview,
      note: note.isEmpty ? null : note,
    );
    await write(() async {
      // Together or not at all: saving again after a failure must not
      // record the expense twice.
      final id = await ref.read(databaseProvider).transaction(() async {
        final id = await ref
            .read(entryWriterProvider)
            .saveExpense(
              _group,
              draft,
              minorUnits: widget.data.minorUnits,
              existing: _expense,
            );
        await _receiptsRepository.add(_group, id, _receipts.picked);
        return id;
      });
      _saved = true;
      return id;
    });
  }

  Future<void> _delete() async {
    final l10n = AppLocalizations.of(context);
    final expense = _expense!;
    if (!await confirmDelete(
      context,
      l10n.expenseDeleteConfirm(expense.title),
    )) {
      return;
    }
    await write(
      () => ref.read(entryWriterProvider).deleteExpense(_group, expense),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final data = widget.data;
    final names = MemberNames(l10n, data.members, me: _group.me);
    final enabled = _editable && !saving;
    final codes = [...data.minorUnits.keys]..sort();
    final expense = _expense;

    return Form(
      key: _formKey,
      autovalidateMode: _submitted
          ? AutovalidateMode.onUserInteraction
          : AutovalidateMode.disabled,
      child: EntryFormScaffold(
        header: widget.header,
        title: expense == null
            ? l10n.expenseCreateTitle
            : _editable
            ? l10n.expenseEditTitle
            : l10n.expenseViewTitle,
        onSave: _editable && !saving ? _save : null,
        onDelete: expense != null && _editable && !saving ? _delete : null,
        children: [
          if (!_editable) ...[
            FormNote(l10n.expenseReadOnly),
            const SizedBox(height: 16),
          ],
          TextFormField(
            controller: _title,
            enabled: enabled,
            autofocus: expense == null,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(
              labelText: l10n.expenseTitle,
              hintText: l10n.expenseTitleHint,
            ),
            validator: (value) {
              final length = (value ?? '').trim().runes.length;
              return length < 1 || length > titleMax
                  ? l10n.expenseTitleInvalid
                  : null;
            },
          ),
          const SizedBox(height: 16),
          AmountFields(
            controller: _amount,
            currency: _currency,
            currencies: codes,
            enabled: enabled,
            onAmountChanged: _update,
            onCurrencyChanged: (code) {
              _currency = code;
              _rate.update(_currency, _date);
              _update();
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
          DropdownButtonFormField<String?>(
            // Starts anew when the chosen category is deleted.
            key: ValueKey(_category),
            isExpanded: true,
            initialValue: _category,
            decoration: InputDecoration(labelText: l10n.category),
            onChanged: enabled
                ? (id) => setState(() => _categoryId = id)
                : null,
            items: [
              DropdownMenuItem(
                child: _CategoryLabel(category: null, l10n: l10n),
              ),
              for (final category in sortedCategories(l10n, data.categories))
                DropdownMenuItem(
                  value: category.id,
                  child: _CategoryLabel(category: category, l10n: l10n),
                ),
            ],
          ),
          const SizedBox(height: 16),
          if (_several)
            Text(l10n.payer, style: theme.textTheme.titleMedium)
          else
            DropdownButtonFormField<String>(
              // Starts anew with the first payer after several.
              key: ValueKey(_payerId),
              isExpanded: true,
              initialValue: _payerId,
              decoration: InputDecoration(labelText: l10n.payer),
              onChanged: enabled
                  ? (id) => setState(() => _payerId = id ?? _payerId)
                  : null,
              items: [
                for (final member in _members)
                  DropdownMenuItem(
                    value: member.id,
                    child: Text(
                      names.who(member.id),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
              ],
            ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(l10n.payersSeveral),
            value: _several,
            onChanged: enabled ? _switchPayers : null,
          ),
          if (_several)
            SplitEditor.payers(
              input: _payers,
              preview: _payerPreview,
              names: names.who,
              currency: _currency,
              decimals: _decimals,
              showErrors: _submitted,
              enabled: enabled,
              onChanged: _update,
            ),
          const SizedBox(height: 24),
          SplitEditor(
            input: _split,
            preview: _preview,
            names: names.who,
            currency: _currency,
            decimals: _decimals,
            showErrors: _submitted,
            enabled: enabled,
            onChanged: _update,
          ),
          const SizedBox(height: 24),
          ReceiptSection(
            group: _group,
            expenseId: expense?.id,
            editable: _editable,
            enabled: !saving,
            draft: _receipts,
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
          if (expense?.createdBy case final createdBy?) ...[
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

class _CategoryLabel extends StatelessWidget {
  const _CategoryLabel({required this.category, required this.l10n});

  final CategoryRow? category;
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Icon(categoryIcon(category), size: 20),
      const SizedBox(width: 12),
      Flexible(
        child: Text(
          categoryName(l10n, category),
          overflow: TextOverflow.ellipsis,
        ),
      ),
    ],
  );
}
