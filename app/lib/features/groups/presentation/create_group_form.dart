import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:schplitt/core/api/api_failure.dart';
import 'package:schplitt/core/auth/auth_controller.dart';
import 'package:schplitt/core/format/names.dart';
import 'package:schplitt/core/layout/adaptive_shell.dart';
import 'package:schplitt/core/router.dart';
import 'package:schplitt/core/settings/device_settings.dart';
import 'package:schplitt/core/sync/sync_controller.dart';
import 'package:schplitt/core/widgets/currency_menu.dart';
import 'package:schplitt/features/account/data/account_repository.dart';
import 'package:schplitt/features/groups/data/groups_repository.dart';
import 'package:schplitt/features/groups/data/local_groups.dart';
import 'package:schplitt/l10n/app_localizations.dart';

/// Opens [CreateGroupForm]: a bottom sheet on phones, a dialog on wide
/// screens.
Future<void> showCreateGroup(BuildContext context) {
  if (isWide(context)) {
    return showDialog<void>(
      context: context,
      builder: (context) => Dialog(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: const CreateGroupForm(),
        ),
      ),
    );
  }
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (context) => Padding(
      // Stays above the keyboard.
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: const CreateGroupForm(),
    ),
  );
}

/// Name and base currency of a new group the user will own.
class CreateGroupForm extends ConsumerStatefulWidget {
  const CreateGroupForm({super.key});

  @override
  ConsumerState<CreateGroupForm> createState() => _CreateGroupFormState();
}

class _CreateGroupFormState extends ConsumerState<CreateGroupForm> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _currencyField = TextEditingController();
  String? _currency;
  String? _currencyError;
  String? _error;
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    _currencyField.dispose();
    super.dispose();
  }

  Future<void> _submit(String shown, List<String> codes) async {
    final l10n = AppLocalizations.of(context);
    // A code typed into the filter counts like one picked from the list;
    // anything else would be dropped without a word.
    final currency = currencyCodeIn(_currencyField.text, [...codes, shown]);
    setState(
      () => _currencyError = currency != null
          ? null
          : l10n.profileCurrencyInvalid,
    );
    if (!_formKey.currentState!.validate() || currency == null) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      // Signed out, the group lives on this device (ADR 0007).
      if (ref.read(authControllerProvider) == null) {
        final id = await ref
            .read(localGroupsProvider)
            .create(
              name: _name.text.trim(),
              baseCurrency: currency,
              myName:
                  ref.read(deviceSettingsProvider).guestName ??
                  l10n.guestNameDefault,
              language: Localizations.localeOf(context).languageCode,
            );
        if (!mounted) return;
        final router = GoRouter.of(context);
        Navigator.of(context).pop();
        router.go(Routes.group(id));
        return;
      }
      final created = await ref
          .read(groupCreatorProvider)
          .create(name: _name.text.trim(), baseCurrency: currency);
      if (!mounted) return;
      final router = GoRouter.of(context);
      final sync = ref.read(syncControllerProvider.notifier);
      Navigator.of(context).pop();
      if (created.stored) {
        router.go(Routes.group(created.id));
      } else {
        unawaited(sync.sync());
      }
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
    final signedIn = ref.watch(
      authControllerProvider.select((session) => session != null),
    );
    final currency =
        _currency ??
        (signedIn ? ref.watch(meProvider).value?.defaultCurrency : null) ??
        'EUR';

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l10n.groupCreateTitle, style: theme.textTheme.titleLarge),
            const SizedBox(height: 4),
            Text(
              signedIn
                  ? l10n.groupCreateDescription
                  : l10n.groupCreateLocalDescription,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 20),
            TextFormField(
              controller: _name,
              autofocus: true,
              enabled: !_saving,
              maxLength: nameMax,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                labelText: l10n.groupName,
                hintText: l10n.groupNameHint,
              ),
              validator: (value) =>
                  isValidName(value ?? '') ? null : l10n.groupNameInvalid,
            ),
            const SizedBox(height: 12),
            CurrencyMenu(
              controller: _currencyField,
              currency: currency,
              codes: codes,
              errorText: _currencyError,
              enabled: !_saving,
              label: l10n.groupBaseCurrency,
              helperText: l10n.groupBaseCurrencyHint,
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
                  onPressed: _saving ? null : () => Navigator.of(context).pop(),
                  child: Text(l10n.cancel),
                ),
                const SizedBox(width: 8),
                FilledButton(
                  onPressed: _saving ? null : () => _submit(currency, codes),
                  child: Text(l10n.groupCreateSubmit),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
