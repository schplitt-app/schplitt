import 'package:material_ui/material_ui.dart';
import 'package:schplitt/features/entries/presentation/expense_form.dart';
import 'package:schplitt/features/entries/presentation/form_parts.dart';
import 'package:schplitt/features/entries/presentation/payment_form.dart';
import 'package:schplitt/l10n/app_localizations.dart';

enum EntryKind { expense, payment }

/// A new expense or payment, behind one button (tester feedback): the
/// expense form, with a switch at the top to record a payment instead.
/// Switching starts the other form empty.
class NewEntryForm extends StatefulWidget {
  const NewEntryForm({
    required this.data,
    this.kind = EntryKind.expense,
    super.key,
  });

  final EntryFormData data;
  final EntryKind kind;

  @override
  State<NewEntryForm> createState() => _NewEntryFormState();
}

class _NewEntryFormState extends State<NewEntryForm> {
  late EntryKind _kind = widget.kind;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final header = Semantics(
      label: l10n.entryKind,
      child: SegmentedButton<EntryKind>(
        showSelectedIcon: false,
        segments: [
          ButtonSegment(
            value: EntryKind.expense,
            icon: const Icon(Icons.receipt_long_outlined),
            label: Text(l10n.entryKindExpense),
          ),
          ButtonSegment(
            value: EntryKind.payment,
            icon: const Icon(Icons.payments_outlined),
            label: Text(l10n.entryKindPayment),
          ),
        ],
        selected: {_kind},
        onSelectionChanged: (kinds) => setState(() => _kind = kinds.single),
      ),
    );
    return switch (_kind) {
      EntryKind.expense => ExpenseForm(
        key: const ValueKey(EntryKind.expense),
        data: widget.data,
        header: header,
      ),
      EntryKind.payment => PaymentForm(
        key: const ValueKey(EntryKind.payment),
        data: widget.data,
        header: header,
      ),
    };
  }
}
