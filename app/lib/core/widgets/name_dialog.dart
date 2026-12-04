import 'package:material_ui/material_ui.dart';
import 'package:schplitt/core/format/names.dart';
import 'package:schplitt/l10n/app_localizations.dart';

/// Asks for a name, such as a placeholder's or a category's; the trimmed
/// name, or `null` if cancelled. [validator] answers an error text for
/// what the user typed, or `null` if it may be saved.
Future<String?> showNameDialog(
  BuildContext context, {
  required String title,
  required String submit,
  required String? Function(String name) validator,
  String initial = '',
  String? description,
  int maxLength = nameMax,
}) => showDialog<String>(
  context: context,
  builder: (context) => _NameDialog(
    title: title,
    submit: submit,
    validator: validator,
    initial: initial,
    description: description,
    maxLength: maxLength,
  ),
);

class _NameDialog extends StatefulWidget {
  const _NameDialog({
    required this.title,
    required this.submit,
    required this.validator,
    required this.initial,
    required this.description,
    required this.maxLength,
  });

  final String title;
  final String submit;
  final String? Function(String name) validator;
  final String initial;
  final String? description;
  final int maxLength;

  @override
  State<_NameDialog> createState() => _NameDialogState();
}

class _NameDialogState extends State<_NameDialog> {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _submit() {
    if (_formKey.currentState!.validate()) {
      Navigator.of(context).pop(_name.text.trim());
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(widget.title),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (widget.description case final description?) ...[
              Text(description),
              const SizedBox(height: 16),
            ],
            TextFormField(
              controller: _name,
              autofocus: true,
              maxLength: widget.maxLength,
              textCapitalization: TextCapitalization.words,
              decoration: InputDecoration(labelText: l10n.groupName),
              onFieldSubmitted: (_) => _submit(),
              validator: (value) => widget.validator(value ?? ''),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.cancel),
        ),
        FilledButton(onPressed: _submit, child: Text(widget.submit)),
      ],
    );
  }
}
