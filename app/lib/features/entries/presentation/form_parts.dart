import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:schplitt/core/db/app_database.dart';
import 'package:schplitt/core/format/dates.dart';
import 'package:schplitt/core/layout/adaptive_shell.dart';
import 'package:schplitt/core/sync/sync_controller.dart';
import 'package:schplitt/core/theme/schplitt_colors.dart';
import 'package:schplitt/core/widgets/currency_menu.dart';
import 'package:schplitt/features/entries/data/entry_writer.dart';
import 'package:schplitt/features/entries/domain/rates.dart';
import 'package:schplitt/features/entries/presentation/rate_section.dart';
import 'package:schplitt/l10n/app_localizations.dart';

/// Opens an expense or payment [form]: full screen on phones, a dialog
/// on wide screens. Over the navigation bar, which the form replaces.
Future<void> showEntryForm(BuildContext context, Widget form) {
  if (isWide(context)) {
    return showDialog<void>(
      context: context,
      builder: (context) => Dialog(
        clipBehavior: Clip.antiAlias,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: 560,
            maxHeight: MediaQuery.sizeOf(context).height * 0.9,
          ),
          child: form,
        ),
      ),
    );
  }
  return Navigator.of(
    context,
    rootNavigator: true,
  ).push(MaterialPageRoute<void>(fullscreenDialog: true, builder: (_) => form));
}

/// The frame of a form: a close button, [title], and save and delete
/// when the user may change the entry.
class EntryFormScaffold extends StatelessWidget {
  const EntryFormScaffold({
    required this.title,
    required this.children,
    this.header,
    this.onSave,
    this.onDelete,
    super.key,
  });

  final String title;
  final List<Widget> children;

  /// Above the fields, e.g. the switch between an expense and a payment.
  final Widget? header;

  /// `null` hides the button: the user may not change the entry.
  final VoidCallback? onSave;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(
        leading: const CloseButton(),
        title: Text(title),
        actions: [
          if (onDelete case final onDelete?)
            IconButton(
              tooltip: l10n.delete,
              icon: const Icon(Icons.delete_outline),
              onPressed: onDelete,
            ),
          if (onSave case final onSave?)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: FilledButton(onPressed: onSave, child: Text(l10n.save)),
            ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: ReadableWidth(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
            children: [
              if (header case final header?) ...[
                header,
                const SizedBox(height: 16),
              ],
              ...children,
            ],
          ),
        ),
      ),
    );
  }
}

/// Asks before deleting or removing; [message] says what goes, [title]
/// and [action] default to deleting.
Future<bool> confirmDelete(
  BuildContext context,
  String message, {
  String? title,
  String? action,
}) async {
  final l10n = AppLocalizations.of(context);
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title ?? l10n.deleteConfirmTitle),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: Theme.of(context).colorScheme.error,
            foregroundColor: Theme.of(context).colorScheme.onError,
          ),
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(action ?? l10n.delete),
        ),
      ],
    ),
  );
  return confirmed ?? false;
}

/// A short note on a sunken background, e.g. why a form is read-only.
class FormNote extends StatelessWidget {
  const FormNote(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<SchplittColors>()!;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: colors.sunken,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(text),
    );
  }
}

/// The amount with its currency, side by side.
class AmountFields extends StatelessWidget {
  const AmountFields({
    required this.controller,
    required this.currency,
    required this.currencies,
    required this.enabled,
    required this.onAmountChanged,
    required this.onCurrencyChanged,
    required this.validator,
    super.key,
  });

  final TextEditingController controller;
  final String currency;

  /// The codes to choose from, sorted.
  final List<String> currencies;
  final bool enabled;
  final VoidCallback onAmountChanged;
  final ValueChanged<String> onCurrencyChanged;
  final FormFieldValidator<String> validator;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: TextFormField(
            controller: controller,
            enabled: enabled,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            textAlign: TextAlign.end,
            style: theme.textTheme.titleLarge?.copyWith(
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
            decoration: InputDecoration(
              labelText: l10n.amount,
              errorMaxLines: 3,
            ),
            onChanged: (_) => onAmountChanged(),
            validator: validator,
          ),
        ),
        const SizedBox(width: 12),
        SizedBox(
          width: 132,
          child: CurrencyMenu(
            // A new menu when the code changes from outside.
            key: ValueKey(currency),
            currency: currency,
            codes: currencies,
            enabled: enabled,
            label: l10n.currency,
            onSelected: (code) {
              if (code != currency) onCurrencyChanged(code);
            },
          ),
        ),
      ],
    );
  }
}

/// A day, chosen with the date picker.
class DateField extends StatelessWidget {
  const DateField({
    required this.label,
    required this.day,
    required this.enabled,
    required this.onChanged,
    super.key,
  });

  final String label;

  /// An ISO day.
  final String day;
  final bool enabled;
  final ValueChanged<String> onChanged;

  Future<void> _pick(BuildContext context) async {
    final current = parseDay(day);
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime(current.year, current.month, current.day),
      firstDate: DateTime(1970),
      lastDate: DateTime(2100),
    );
    if (picked != null) onChanged(isoDay(picked));
  }

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context).toLanguageTag();
    return InkWell(
      onTap: enabled ? () => _pick(context) : null,
      borderRadius: BorderRadius.circular(8),
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          enabled: enabled,
          suffixIcon: const Icon(Icons.calendar_today_outlined),
        ),
        child: Text(DateFormat.yMMMEd(locale).format(parseDay(day))),
      ),
    );
  }
}

/// Notes have up to 2000 characters (ADR 0005).
const noteMax = 2000;

/// What the entry forms need of their group, as the store has it now.
class EntryFormData {
  const EntryFormData({
    required this.group,
    required this.members,
    required this.categories,
    required this.minorUnits,
  });

  final GroupRow group;

  /// All members the store knows, removed ones included.
  final List<MemberRow> members;
  final List<CategoryRow> categories;
  final Map<String, int> minorUnits;

  /// Current members, the user first and the others by name.
  List<MemberRow> get current => [
    ...members.where((m) => m.id == group.me && !m.removed),
    ...members.where((m) => m.id != group.me && !m.removed),
  ];
}

/// What the expense and payment forms share: the rate and the note, and
/// saving or deleting, which stores the change, closes the form and lets
/// the sync send it; a failure stays in the form as [error].
mixin EntryFormWriting<T extends ConsumerStatefulWidget> on ConsumerState<T> {
  bool saving = false;
  String? error;

  /// The rate to the group's base currency; call [startEntry] first.
  late final RateController rate;

  late final TextEditingController note;

  /// Sets up [rate] for an entry of [group] in [currency] on [day], with
  /// the rate the entry has [stored], and [note] with [noteText].
  void startEntry({
    required GroupRow group,
    required String locale,
    required String currency,
    required String day,
    required StoredRate? stored,
    required String? noteText,
  }) {
    note = TextEditingController(text: noteText ?? '');
    rate = RateController(
      to: group.baseCurrency,
      lookup: ref.read(ecbRatesProvider).lookup,
      estimateOf: ref.read(entryWriterProvider).estimate,
      locale: locale,
      stored: stored,
    )..addListener(_rateChanged);
    rate.update(currency, day);
  }

  void _rateChanged() => setState(() {});

  /// The note as saved: trimmed, `null` if empty.
  String? get noteValue {
    final text = note.text.trim();
    return text.isEmpty ? null : text;
  }

  @override
  void dispose() {
    note.dispose();
    rate
      ..removeListener(_rateChanged)
      ..dispose();
    super.dispose();
  }

  Future<void> write(Future<Object?> Function() change) async {
    setState(() {
      saving = true;
      error = null;
    });
    try {
      await change();
    } on Object catch (failure, trace) {
      if (mounted) {
        final l10n = AppLocalizations.of(context);
        setState(() {
          saving = false;
          error = failure is EntryGoneException
              ? l10n.entryGone
              : l10n.entrySaveFailed;
        });
      }
      // A bug rather than a failure: report it, with the form usable.
      if (failure is! Exception) Error.throwWithStackTrace(failure, trace);
      return;
    }
    if (!mounted) return;
    unawaited(ref.read(syncControllerProvider.notifier).sync());
    Navigator.of(context).pop();
  }

  /// Says why saving waits for the rate, unless the rate field says so.
  void showRateMissing() {
    if (!rate.typed) {
      setState(() => error = AppLocalizations.of(context).rateMissing);
    }
  }
}

/// The end of an entry form: the note, who recorded the entry, and what
/// went wrong saving it.
class EntryFormFooter extends StatelessWidget {
  const EntryFormFooter({
    required this.note,
    required this.enabled,
    this.createdBy,
    this.error,
    super.key,
  });

  final TextEditingController note;
  final bool enabled;

  /// The name of who recorded the entry; `null` for a new one.
  final String? createdBy;
  final String? error;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextFormField(
          controller: note,
          enabled: enabled,
          minLines: 2,
          maxLines: 6,
          textCapitalization: TextCapitalization.sentences,
          decoration: InputDecoration(labelText: l10n.note),
          validator: (value) => (value ?? '').trim().runes.length > noteMax
              ? l10n.noteTooLong
              : null,
        ),
        if (createdBy case final createdBy?) ...[
          const SizedBox(height: 16),
          Text(
            l10n.entryCreatedBy(createdBy),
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
    );
  }
}
