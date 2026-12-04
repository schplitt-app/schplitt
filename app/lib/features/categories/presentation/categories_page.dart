import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:schplitt/core/db/app_database.dart';
import 'package:schplitt/core/layout/adaptive_shell.dart';
import 'package:schplitt/core/sync/sync_controller.dart';
import 'package:schplitt/core/sync/sync_store.dart';
import 'package:schplitt/core/theme/schplitt_colors.dart';
import 'package:schplitt/core/widgets/name_dialog.dart';
import 'package:schplitt/features/categories/data/category_writer.dart';
import 'package:schplitt/features/categories/domain/categories.dart';
import 'package:schplitt/features/entries/presentation/form_parts.dart';
import 'package:schplitt/features/entries/presentation/labels.dart';
import 'package:schplitt/features/groups/data/groups_repository.dart';
import 'package:schplitt/l10n/app_localizations.dart';

/// The group's own categories (ADR 0005): every member adds them, and
/// changes them as [canChangeCategory] allows. Works offline; the sync
/// sends the changes.
class CategoriesPage extends ConsumerWidget {
  const CategoriesPage({required this.group, super.key});

  /// The group as the page opened; the page follows its latest state.
  final GroupRow group;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodyMedium?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final current = ref.watch(groupProvider(group.id)).value ?? group;
    final categories =
        ref.watch(categoriesProvider(group.id)).value ?? const <CategoryRow>[];
    final own = [
      for (final category in categories)
        if (category.key == null) category,
    ]..sort((a, b) => a.name!.toLowerCase().compareTo(b.name!.toLowerCase()));
    final pending =
        ref.watch(pendingIdsProvider(group.id)).value ?? const <String>{};

    return Scaffold(
      appBar: AppBar(title: Text(l10n.categoriesTitle)),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _add(context, ref, current),
        icon: const Icon(Icons.add),
        label: Text(l10n.categoryAdd),
      ),
      body: SafeArea(
        top: false,
        child: ReadableWidth(
          child: ListView(
            // Room for the button below the last category.
            padding: const EdgeInsets.fromLTRB(0, 8, 0, 96),
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: Text(l10n.categoriesHint, style: muted),
              ),
              if (own.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(l10n.categoriesNone),
                ),
              for (final category in own)
                _CategoryTile(
                  group: current,
                  category: category,
                  pending: pending.contains(category.id),
                ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                child: Text(l10n.categoriesRightsHint, style: muted),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _add(BuildContext context, WidgetRef ref, GroupRow group) async {
    final l10n = AppLocalizations.of(context);
    final name = await _askName(
      context,
      ref,
      group.id,
      title: l10n.categoryAddTitle,
      submit: l10n.categoryAddSubmit,
    );
    if (name == null || !context.mounted) return;
    await _write(
      context,
      ref,
      () => ref.read(categoryWriterProvider).add(group, name),
    );
  }
}

enum _Action { rename, delete }

class _CategoryTile extends ConsumerWidget {
  const _CategoryTile({
    required this.group,
    required this.category,
    required this.pending,
  });

  final GroupRow group;
  final CategoryRow category;

  /// Changed here and not sent yet.
  final bool pending;

  Future<void> _run(BuildContext context, WidgetRef ref, _Action action) async {
    final l10n = AppLocalizations.of(context);
    final writer = ref.read(categoryWriterProvider);
    final name = category.name!;
    switch (action) {
      case _Action.rename:
        final renamed = await _askName(
          context,
          ref,
          group.id,
          title: l10n.categoryRenameTitle,
          submit: l10n.save,
          initial: name,
          except: category.id,
        );
        if (renamed == null || renamed == name || !context.mounted) return;
        await _write(
          context,
          ref,
          () => writer.rename(group, category, renamed),
        );
      case _Action.delete:
        final confirmed = await confirmDelete(
          context,
          l10n.categoryDeleteQuestion,
          title: l10n.categoryDeleteTitle(name),
        );
        if (!confirmed || !context.mounted) return;
        await _write(context, ref, () => writer.delete(group, category));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final colors = Theme.of(context).extension<SchplittColors>()!;
    final name = category.name!;
    return ListTile(
      minTileHeight: 56,
      leading: CircleAvatar(
        backgroundColor: colors.accentSoft,
        foregroundColor: colors.accent,
        child: Icon(categoryIcon(category), size: 20),
      ),
      title: Text(name, maxLines: 1, overflow: TextOverflow.ellipsis),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (pending)
            Tooltip(
              message: l10n.entryPending,
              child: Icon(
                Icons.cloud_upload_outlined,
                size: 18,
                color: colors.muted,
                semanticLabel: l10n.entryPending,
              ),
            ),
          if (canChangeCategory(group, category))
            PopupMenuButton<_Action>(
              tooltip: l10n.categoryActions(name),
              onSelected: (action) => _run(context, ref, action),
              itemBuilder: (context) => [
                PopupMenuItem(
                  value: _Action.rename,
                  child: Text(l10n.categoryRename),
                ),
                PopupMenuItem(value: _Action.delete, child: Text(l10n.delete)),
              ],
            ),
        ],
      ),
    );
  }
}

/// Asks for a category name that is valid and not taken by another
/// category than [except], among those stored when the user submits;
/// `null` if cancelled.
Future<String?> _askName(
  BuildContext context,
  WidgetRef ref,
  String groupId, {
  required String title,
  required String submit,
  String initial = '',
  String? except,
}) {
  final l10n = AppLocalizations.of(context);
  return showNameDialog(
    context,
    title: title,
    submit: submit,
    initial: initial,
    maxLength: categoryNameMax,
    validator: (name) {
      if (!isValidCategoryName(name)) return l10n.categoryNameInvalid;
      final categories =
          ref.read(categoriesProvider(groupId)).value ?? const <CategoryRow>[];
      if (isCategoryNameTaken(categories, name, except: except)) {
        return l10n.categoryNameTaken;
      }
      return null;
    },
  );
}

/// Stores [change] and lets the sync send it; tells the user if storing
/// failed, e.g. because a sync deleted the category meanwhile.
Future<void> _write(
  BuildContext context,
  WidgetRef ref,
  Future<Object?> Function() change,
) async {
  final l10n = AppLocalizations.of(context);
  final messenger = ScaffoldMessenger.of(context);
  try {
    await change();
  } on Exception {
    messenger.showSnackBar(SnackBar(content: Text(l10n.entrySaveFailed)));
    return;
  }
  unawaited(ref.read(syncControllerProvider.notifier).sync());
}
