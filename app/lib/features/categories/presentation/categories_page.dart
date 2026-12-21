import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:schplitt/core/db/app_database.dart';
import 'package:schplitt/core/layout/adaptive_shell.dart';
import 'package:schplitt/core/sync/sync_controller.dart';
import 'package:schplitt/core/sync/sync_store.dart';
import 'package:schplitt/core/theme/schplitt_colors.dart';
import 'package:schplitt/features/categories/data/category_writer.dart';
import 'package:schplitt/features/categories/domain/categories.dart';
import 'package:schplitt/features/categories/presentation/category_dialog.dart';
import 'package:schplitt/features/entries/presentation/form_parts.dart';
import 'package:schplitt/features/entries/presentation/labels.dart';
import 'package:schplitt/features/groups/data/groups_repository.dart';
import 'package:schplitt/l10n/app_localizations.dart';

/// The group's categories (ADR 0005), built-in ones and its own: every
/// member adds some, and changes them as [canChangeCategory] and
/// [canChangeBuiltInCategories] allow. Below them, the built-in ones the
/// group deleted. Works offline; the sync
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
    final stored = ref.watch(groupProvider(group.id)).value;
    final current = stored ?? group;
    final loaded = ref.watch(categoriesProvider(group.id)).value;
    final categories = loaded ?? const <CategoryRow>[];
    final changesBuiltIns = canChangeBuiltInCategories(current);
    // Not while the categories load, nor once a sync dropped the group:
    // then all of them are missing without anyone having deleted them.
    final known = stored != null && loaded != null;
    final deleted =
        known && (current.local || current.builtInCategoriesDeletable)
        ? deletedBuiltInCategories(current, categories)
        : const <CategoryRow>[];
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
              if (categories.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(l10n.categoriesNone),
                ),
              for (final category in sortedCategories(l10n, categories))
                _CategoryTile(
                  group: current,
                  category: category,
                  pending: pending.contains(category.id),
                ),
              if (deleted.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 24, 16, 8),
                  child: Semantics(
                    header: true,
                    child: Text(
                      l10n.categoriesDeletedTitle,
                      style: theme.textTheme.titleMedium,
                    ),
                  ),
                ),
              for (final category in deleted)
                _DeletedTile(
                  category: category,
                  pending: pending.contains(category.id),
                  onRestore: changesBuiltIns
                      ? () => unawaited(
                          _write(
                            context,
                            ref,
                            () => ref
                                .read(categoryWriterProvider)
                                .restore(current, category),
                          ),
                        )
                      : null,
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
    final chosen = await _ask(
      context,
      ref,
      group,
      title: l10n.categoryAddTitle,
      submit: l10n.categoryAddSubmit,
    );
    if (chosen == null || !context.mounted) return;
    await _write(
      context,
      ref,
      () => ref
          .read(categoryWriterProvider)
          .add(group, chosen.name, icon: chosen.icon),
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
    final name = categoryName(l10n, category);
    switch (action) {
      case _Action.rename:
        final chosen = await _ask(
          context,
          ref,
          group,
          title: l10n.categoryRenameTitle,
          submit: l10n.save,
          initialName: name,
          initialIcon: category.icon,
          except: category.id,
        );
        if (chosen == null || !context.mounted) return;
        final unchanged =
            chosen.name == name &&
            (chosen.icon == null || chosen.icon == (category.icon ?? 'tag'));
        // An icon this version does not know stays unless the user picks
        // another: until then `chosen.icon` is null.
        if (unchanged) return;
        await _write(
          context,
          ref,
          () => writer.rename(group, category, chosen.name, icon: chosen.icon),
        );
      case _Action.delete:
        final confirmed = await confirmDelete(
          context,
          category.key == null
              ? l10n.categoryDeleteQuestion
              : l10n.categoryDeleteBuiltInQuestion,
          title: l10n.categoryDeleteTitle(name),
        );
        if (!confirmed || !context.mounted) return;
        await _write(context, ref, () => writer.delete(group, category));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final name = categoryName(l10n, category);
    final renamable = canChangeCategory(group, category);
    final deletable =
        renamable ||
        (category.key != null && canChangeBuiltInCategories(group));
    return ListTile(
      minTileHeight: 56,
      leading: _Icon(category),
      title: Text(name, maxLines: 1, overflow: TextOverflow.ellipsis),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (pending) const _Pending(),
          if (deletable)
            PopupMenuButton<_Action>(
              tooltip: l10n.categoryActions(name),
              onSelected: (action) => _run(context, ref, action),
              itemBuilder: (context) => [
                if (renamable)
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

/// A built-in category the group deleted.
class _DeletedTile extends StatelessWidget {
  const _DeletedTile({
    required this.category,
    required this.pending,
    required this.onRestore,
  });

  final CategoryRow category;

  /// Deleted here and not sent yet.
  final bool pending;

  /// `null` if the user may not.
  final VoidCallback? onRestore;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final name = categoryName(l10n, category);
    return ListTile(
      minTileHeight: 56,
      leading: _Icon(category),
      title: Text(name, maxLines: 1, overflow: TextOverflow.ellipsis),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (pending) const _Pending(),
          if (onRestore != null)
            TextButton(
              onPressed: onRestore,
              child: Text(
                l10n.categoryRestore,
                semanticsLabel: l10n.categoryRestoreName(name),
              ),
            ),
        ],
      ),
    );
  }
}

class _Icon extends StatelessWidget {
  const _Icon(this.category);

  final CategoryRow category;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<SchplittColors>()!;
    return CircleAvatar(
      backgroundColor: colors.accentSoft,
      foregroundColor: colors.accent,
      child: Icon(categoryIcon(category), size: 20),
    );
  }
}

/// Marks what changed here and is not sent yet.
class _Pending extends StatelessWidget {
  const _Pending();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Tooltip(
      message: l10n.entryPending,
      child: Icon(
        Icons.cloud_upload_outlined,
        size: 18,
        color: Theme.of(context).extension<SchplittColors>()!.muted,
        semanticLabel: l10n.entryPending,
      ),
    );
  }
}

/// Asks for a category name that is valid and not taken by another
/// category than [except], among those stored when the user submits, and
/// an icon where the group can have them; `null` if cancelled.
Future<CategoryChoice?> _ask(
  BuildContext context,
  WidgetRef ref,
  GroupRow group, {
  required String title,
  required String submit,
  String initialName = '',
  String? initialIcon,
  String? except,
}) {
  final l10n = AppLocalizations.of(context);
  final groupId = group.id;
  return showCategoryDialog(
    context,
    title: title,
    submit: submit,
    initialName: initialName,
    initialIcon: initialIcon,
    withIcons: canChooseCategoryIcons(group),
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
