import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:schplitt/features/activity/presentation/activity_tab.dart';
import 'package:schplitt/features/entries/presentation/form_parts.dart';
import 'package:schplitt/features/groups/data/groups_repository.dart';
import 'package:schplitt/l10n/app_localizations.dart';

/// Who changed what in a group (ADR 0006), opened from the group's menu.
/// The log is the server's: groups only on this device have none.
class ActivityPage extends ConsumerWidget {
  const ActivityPage({required this.groupId, super.key});

  final String groupId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final group = ref.watch(groupProvider(groupId));
    final members = ref.watch(membersProvider(groupId)).value;
    final categories = ref.watch(categoriesProvider(groupId)).value;
    final minorUnits = ref.watch(minorUnitsProvider).value;
    final groupRow = group.value;

    Widget message(String text) => Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Text(
          text,
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyLarge?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ),
    );

    final Widget body;
    if (group.hasValue && groupRow == null) {
      // Gone with a sync: deleted, or the user left.
      body = message(l10n.errorNotFound);
    } else if (groupRow == null ||
        members == null ||
        categories == null ||
        minorUnits == null) {
      body = const Center(child: CircularProgressIndicator());
    } else if (groupRow.local) {
      body = message(l10n.activityLocal);
    } else {
      body = ActivityTab(
        data: EntryFormData(
          group: groupRow,
          members: members,
          categories: categories,
          minorUnits: minorUnits,
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: Text(l10n.tabActivity)),
      body: body,
    );
  }
}
