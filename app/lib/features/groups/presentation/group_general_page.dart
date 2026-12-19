import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:schplitt/core/db/app_database.dart';
import 'package:schplitt/core/format/names.dart';
import 'package:schplitt/core/layout/adaptive_shell.dart';
import 'package:schplitt/core/widgets/currency_menu.dart';
import 'package:schplitt/features/entries/data/entries_repository.dart';
import 'package:schplitt/features/entries/presentation/form_parts.dart';
import 'package:schplitt/features/groups/data/groups_repository.dart';
import 'package:schplitt/features/members/data/group_admin.dart';
import 'package:schplitt/features/members/domain/access.dart';
import 'package:schplitt/features/members/presentation/members_tab.dart';
import 'package:schplitt/l10n/app_localizations.dart';

/// The group's name and base currency (ADR 0004): a form for owners, just
/// the values for others. Needs the server unless the group is local.
class GroupGeneralPage extends ConsumerStatefulWidget {
  const GroupGeneralPage({required this.group, super.key});

  /// The group the fields start from; changes are based on its version, so
  /// a change someone made meanwhile is not overwritten but answered with
  /// a conflict.
  final GroupRow group;

  @override
  ConsumerState<GroupGeneralPage> createState() => _GroupGeneralPageState();
}

class _GroupGeneralPageState extends ConsumerState<GroupGeneralPage> {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.group.name);
  late String _currency = widget.group.baseCurrency;
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save(GroupRow latest) async {
    if (!_formKey.currentState!.validate()) return;
    final group = widget.group;
    final name = _name.text.trim();
    final navigator = Navigator.of(context);
    if (name == group.name && _currency == group.baseCurrency) {
      navigator.pop();
      return;
    }
    final messenger = ScaffoldMessenger.of(context);
    final message = AppLocalizations.of(context).settingsSaved;
    setState(() => _saving = true);
    final saved = await runOnline(
      context,
      () => ref
          .read(groupAdminProvider)
          .updateGroup(
            // Uploaded meanwhile (ADR 0007), it changes on the server.
            group.copyWith(local: latest.local),
            name: name != group.name ? name : null,
            baseCurrency: _currency != group.baseCurrency ? _currency : null,
          ),
    );
    if (!mounted) return;
    if (!saved) {
      setState(() => _saving = false);
      return;
    }
    messenger.showSnackBar(SnackBar(content: Text(message)));
    navigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final latest = ref.watch(groupProvider(widget.group.id)).value;
    final group = latest ?? widget.group;
    final editable = Access.of(group).canChangeSettings;
    final codes = [...?ref.watch(minorUnitsProvider).value?.keys]..sort();
    // The server refuses a new base currency once there are entries.
    final hasEntries =
        ref.watch(entriesProvider(group.id)).value?.isNotEmpty ?? true;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.settingsGeneral),
        actions: [
          if (editable)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: FilledButton(
                onPressed: _saving ? null : () => _save(group),
                child: Text(l10n.save),
              ),
            ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: ReadableWidth(
          child: Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
              children: editable
                  ? [
                      if (!group.local) ...[
                        Text(
                          l10n.settingsOnline,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 16),
                      ],
                      TextFormField(
                        controller: _name,
                        enabled: !_saving,
                        maxLength: nameMax,
                        textCapitalization: TextCapitalization.sentences,
                        decoration: InputDecoration(labelText: l10n.groupName),
                        validator: (value) => isValidName(value ?? '')
                            ? null
                            : l10n.groupNameInvalid,
                      ),
                      const SizedBox(height: 12),
                      CurrencyMenu(
                        currency: _currency,
                        codes: codes,
                        enabled: !_saving && !hasEntries,
                        label: l10n.groupBaseCurrency,
                        helperText: l10n.settingsCurrencyHint,
                        onSelected: (code) => setState(() => _currency = code),
                      ),
                    ]
                  : [
                      FormNote(l10n.settingsReadOnly),
                      const SizedBox(height: 8),
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(l10n.groupName),
                        subtitle: Text(group.name),
                      ),
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(l10n.groupBaseCurrency),
                        subtitle: Text(group.baseCurrency),
                      ),
                    ],
            ),
          ),
        ),
      ),
    );
  }
}
