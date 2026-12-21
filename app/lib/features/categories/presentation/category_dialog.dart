import 'package:material_ui/material_ui.dart';
import 'package:schplitt/features/categories/domain/categories.dart';
import 'package:schplitt/features/categories/domain/category_icons.dart';
import 'package:schplitt/l10n/app_localizations.dart';

/// What the user chose for a category.
typedef CategoryChoice = ({String name, String? icon});

/// Asks for a category's name and, with [withIcons], its icon; `null` if
/// cancelled. [validator] answers an error text for the trimmed name, or
/// `null` if it may be saved. The icon is `null` unless the user picked
/// one, so an icon this version does not know survives an edit.
Future<CategoryChoice?> showCategoryDialog(
  BuildContext context, {
  required String title,
  required String submit,
  required String? Function(String name) validator,
  required bool withIcons,
  String initialName = '',
  String? initialIcon,
}) => showDialog<CategoryChoice>(
  context: context,
  builder: (context) => _CategoryDialog(
    title: title,
    submit: submit,
    validator: validator,
    withIcons: withIcons,
    initialName: initialName,
    initialIcon: initialIcon,
  ),
);

class _CategoryDialog extends StatefulWidget {
  const _CategoryDialog({
    required this.title,
    required this.submit,
    required this.validator,
    required this.withIcons,
    required this.initialName,
    required this.initialIcon,
  });

  final String title;
  final String submit;
  final String? Function(String name) validator;
  final bool withIcons;
  final String initialName;
  final String? initialIcon;

  @override
  State<_CategoryDialog> createState() => _CategoryDialogState();
}

class _CategoryDialogState extends State<_CategoryDialog> {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.initialName);

  /// What the user picked; until then the initial icon shows.
  String? _picked;

  String get _shown => _picked ?? widget.initialIcon ?? 'tag';

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _submit() {
    if (_formKey.currentState!.validate()) {
      Navigator.of(
        context,
      ).pop((name: _name.text.trim(), icon: widget.withIcons ? _picked : null));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    return AlertDialog(
      title: Text(widget.title),
      scrollable: true,
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextFormField(
              controller: _name,
              autofocus: widget.initialName.isEmpty,
              maxLength: categoryNameMax,
              textCapitalization: TextCapitalization.words,
              decoration: InputDecoration(labelText: l10n.groupName),
              onFieldSubmitted: (_) => _submit(),
              validator: (value) => widget.validator(value ?? ''),
            ),
            if (widget.withIcons) ...[
              const SizedBox(height: 8),
              Text(l10n.categoryIcon),
              const SizedBox(height: 8),
              Wrap(
                spacing: 4,
                runSpacing: 4,
                children: [
                  for (final MapEntry(:key, value: icon)
                      in categoryIcons.entries)
                    IconButton(
                      isSelected: key == _shown,
                      tooltip: categoryIconLabel(l10n, key),
                      style: IconButton.styleFrom(
                        backgroundColor: key == _shown
                            ? colors.primaryContainer
                            : null,
                        foregroundColor: key == _shown
                            ? colors.onPrimaryContainer
                            : null,
                      ),
                      onPressed: () => setState(() => _picked = key),
                      icon: Icon(icon),
                    ),
                ],
              ),
            ],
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
