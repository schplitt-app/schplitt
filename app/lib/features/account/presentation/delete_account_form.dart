import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:schplitt/core/api/api_failure.dart';
import 'package:schplitt/core/layout/adaptive_shell.dart';
import 'package:schplitt/core/sync/sync_store.dart';
import 'package:schplitt/features/account/data/account_repository.dart';
import 'package:schplitt/l10n/app_localizations.dart';
import 'package:schplitt_api/schplitt_api.dart';

/// Opens [DeleteAccountForm]: a bottom sheet on phones, a dialog on wide
/// screens. Completes with the server's answer once the account is
/// deleted there.
Future<DeletedAccountResponse?> showDeleteAccountForm(BuildContext context) {
  const form = DeleteAccountForm();
  if (isWide(context)) {
    return showDialog<DeletedAccountResponse>(
      context: context,
      builder: (context) => Dialog(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: form,
        ),
      ),
    );
  }
  return showModalBottomSheet<DeletedAccountResponse>(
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

/// Whether [typed] is the confirmation [word], in any case and with spaces
/// around it.
bool confirmsDeletion(String typed, String word) =>
    typed.trim().toLowerCase() == word.toLowerCase();

/// Says what deleting the account does and deletes it once the user typed
/// the confirmation word (ADR 0004). If the user is the only admin of a
/// group with other accounts, it names the group instead.
class DeleteAccountForm extends ConsumerStatefulWidget {
  const DeleteAccountForm({super.key});

  @override
  ConsumerState<DeleteAccountForm> createState() => _DeleteAccountFormState();
}

class _DeleteAccountFormState extends ConsumerState<DeleteAccountForm> {
  final _typed = TextEditingController();
  String? _error;
  bool _deleting = false;

  @override
  void initState() {
    super.initState();
    _typed.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _typed.dispose();
    super.dispose();
  }

  Future<void> _delete() async {
    final l10n = AppLocalizations.of(context);
    final navigator = Navigator.of(context);
    setState(() {
      _deleting = true;
      _error = null;
    });
    try {
      final deleted = await ref.read(accountDeleterProvider).delete();
      navigator.pop(deleted);
    } on Exception catch (error) {
      if (!mounted) return;
      if (problemCodeOf(error) == 'sole_owner') {
        // A group needs another admin now; show which.
        ref.invalidate(accountDeletionProvider);
      }
      setState(() {
        _deleting = false;
        _error = apiFailureMessage(l10n, error);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final deletion = ref.watch(accountDeletionProvider);
    final pending = ref.watch(pendingCountProvider).value ?? 0;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(l10n.accountDeleteTitle, style: theme.textTheme.headlineSmall),
          const SizedBox(height: 16),
          ...switch (deletion) {
            AsyncValue(:final error?, hasValue: false) => [
              Text(
                apiFailureMessage(l10n, error),
                style: TextStyle(color: theme.colorScheme.error),
              ),
            ],
            AsyncValue(:final value?) when value.blockingGroups.isNotEmpty => [
              Text(l10n.accountDeleteBlocked),
              const SizedBox(height: 8),
              for (final group in value.blockingGroups)
                Text('• ${group.name}', style: theme.textTheme.titleSmall),
            ],
            AsyncValue(:final value?) => _confirmation(
              l10n,
              theme,
              value,
              pending,
            ),
            _ => [const Center(child: CircularProgressIndicator())],
          },
        ],
      ),
    );
  }

  List<Widget> _confirmation(
    AppLocalizations l10n,
    ThemeData theme,
    AccountDeletionResponse deletion,
    int pending,
  ) {
    final word = l10n.accountDeleteWord;
    final confirmed = confirmsDeletion(_typed.text, word);
    return [
      for (final line in [
        l10n.accountDeletePlaceholders,
        if (deletion.deletedGroups.isNotEmpty)
          l10n.accountDeleteGroups(
            deletion.deletedGroups.map((group) => group.name).join(', '),
          ),
        if (deletion.providerAccount)
          l10n.accountDeleteProviderToo
        else
          l10n.accountDeleteProviderStays,
        if (pending > 0) l10n.accountDeletePending(pending),
      ])
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Text('• $line'),
        ),
      const SizedBox(height: 8),
      TextField(
        controller: _typed,
        enabled: !_deleting,
        autocorrect: false,
        enableSuggestions: false,
        decoration: InputDecoration(
          labelText: l10n.accountDeleteConfirm(word),
          border: const OutlineInputBorder(),
        ),
      ),
      if (_error != null) ...[
        const SizedBox(height: 12),
        Text(_error!, style: TextStyle(color: theme.colorScheme.error)),
      ],
      const SizedBox(height: 16),
      FilledButton(
        style: FilledButton.styleFrom(
          backgroundColor: theme.colorScheme.error,
          foregroundColor: theme.colorScheme.onError,
        ),
        onPressed: confirmed && !_deleting ? _delete : null,
        child: Text(l10n.accountDeleteFinal),
      ),
    ];
  }
}
