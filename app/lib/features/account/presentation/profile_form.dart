import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:schplitt/core/api/api_failure.dart';
import 'package:schplitt/core/format/names.dart';
import 'package:schplitt/core/layout/adaptive_shell.dart';
import 'package:schplitt/core/widgets/currency_menu.dart';
import 'package:schplitt/features/account/data/account_repository.dart';
import 'package:schplitt/features/groups/data/groups_repository.dart';
import 'package:schplitt/l10n/app_localizations.dart';
import 'package:schplitt_api/schplitt_api.dart';

/// Opens [ProfileForm]: a bottom sheet on phones, a dialog on wide
/// screens. Completes with `true` once the profile is saved.
Future<bool?> showProfileForm(BuildContext context, MeResponse me) {
  final form = ProfileForm(me: me);
  if (isWide(context)) {
    return showDialog<bool>(
      context: context,
      builder: (context) => Dialog(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: form,
        ),
      ),
    );
  }
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (context) => Padding(
      // Stays above the keyboard.
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: form,
    ),
  );
}

/// The user's name and default currency (ADR 0004).
class ProfileForm extends ConsumerStatefulWidget {
  const ProfileForm({required this.me, super.key});

  final MeResponse me;

  @override
  ConsumerState<ProfileForm> createState() => _ProfileFormState();
}

class _ProfileFormState extends ConsumerState<ProfileForm> {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.me.displayName);
  late final _currencyField = TextEditingController(
    text: widget.me.defaultCurrency,
  );
  late String _currency = widget.me.defaultCurrency;
  String? _currencyError;
  String? _error;
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    _currencyField.dispose();
    super.dispose();
  }

  Future<void> _submit(List<String> codes) async {
    final l10n = AppLocalizations.of(context);
    // A code typed into the filter counts like one picked from the list;
    // anything else would be dropped without a word.
    final typed = currencyCodeIn(_currencyField.text, [...codes, _currency]);
    setState(
      () => _currencyError = typed != null ? null : l10n.profileCurrencyInvalid,
    );
    if (!_formKey.currentState!.validate() || typed == null) return;
    _currency = typed;
    final name = _name.text.trim();
    // Only what changed. A name that differs only in its Unicode form is
    // sent; the server composes it and sees no change.
    final displayName = name != widget.me.displayName ? name : null;
    final currency = _currency != widget.me.defaultCurrency ? _currency : null;
    if (displayName == null && currency == null) {
      Navigator.of(context).pop(false);
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await ref
          .read(profileEditorProvider)
          .update(displayName: displayName, defaultCurrency: currency);
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on Exception catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = apiFailureMessage(l10n, error);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final codes = [...?ref.watch(minorUnitsProvider).value?.keys]..sort();

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l10n.profileEdit, style: theme.textTheme.titleLarge),
            const SizedBox(height: 20),
            TextFormField(
              controller: _name,
              enabled: !_saving,
              maxLength: nameMax,
              textCapitalization: TextCapitalization.words,
              autofillHints: const [AutofillHints.name],
              decoration: InputDecoration(
                labelText: l10n.profileName,
                helperText: l10n.profileNameHint,
              ),
              validator: (value) =>
                  isValidName(value ?? '') ? null : l10n.groupNameInvalid,
            ),
            const SizedBox(height: 12),
            CurrencyMenu(
              controller: _currencyField,
              currency: _currency,
              codes: codes,
              errorText: _currencyError,
              enabled: !_saving,
              label: l10n.profileCurrency,
              helperText: l10n.profileCurrencyHint,
              onSelected: (code) => setState(() => _currency = code),
            ),
            if (_error case final error?) ...[
              const SizedBox(height: 16),
              Text(error, style: TextStyle(color: theme.colorScheme.error)),
            ],
            const SizedBox(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: _saving
                      ? null
                      : () => Navigator.of(context).pop(false),
                  child: Text(l10n.cancel),
                ),
                const SizedBox(width: 8),
                FilledButton(
                  onPressed: _saving ? null : () => _submit(codes),
                  child: Text(l10n.save),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
