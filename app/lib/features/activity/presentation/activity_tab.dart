import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:schplitt/core/api/api_failure.dart';
import 'package:schplitt/core/format/dates.dart';
import 'package:schplitt/core/layout/adaptive_shell.dart';
import 'package:schplitt/core/theme/schplitt_colors.dart';
import 'package:schplitt/core/widgets/error_view.dart';
import 'package:schplitt/features/activity/data/activity_repository.dart';
import 'package:schplitt/features/activity/presentation/activity_lines.dart';
import 'package:schplitt/features/entries/presentation/form_parts.dart';
import 'package:schplitt/l10n/app_localizations.dart';
import 'package:schplitt_api/schplitt_api.dart';

/// Who changed what in the group and when (ADR 0006), newest first and
/// by day. The log lives on the server only, so this tab needs a
/// connection and says so without one.
class ActivityTab extends ConsumerStatefulWidget {
  const ActivityTab({required this.data, super.key});

  final EntryFormData data;

  @override
  ConsumerState<ActivityTab> createState() => _ActivityTabState();
}

class _ActivityTabState extends ConsumerState<ActivityTab> {
  /// Older pages, loaded on request after the newest one.
  final List<ActivityPageResponse> _older = [];
  bool _loadingMore = false;
  Object? _moreError;

  /// Counts reloads, so an older page asked for before one is dropped:
  /// it would follow a first page that is gone.
  int _generation = 0;

  String get _groupId => widget.data.group.id;

  Future<void> _refresh() async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    setState(() {
      _generation++;
      _older.clear();
      _loadingMore = false;
      _moreError = null;
    });
    try {
      // The list stays while the first page loads again.
      ref.invalidate(activityPageProvider(_groupId));
      await ref.read(activityPageProvider(_groupId).future);
    } on Exception catch (error) {
      messenger.showSnackBar(
        SnackBar(content: Text(apiFailureMessage(l10n, error))),
      );
    }
  }

  Future<void> _loadMore(String cursor) async {
    final generation = _generation;
    setState(() {
      _loadingMore = true;
      _moreError = null;
    });
    try {
      final page = await ref
          .read(activityRepositoryProvider)
          .list(_groupId, cursor: cursor);
      if (mounted && generation == _generation) {
        setState(() => _older.add(page));
      }
    } on Exception catch (error) {
      if (mounted && generation == _generation) {
        setState(() => _moreError = error);
      }
    } finally {
      if (mounted && generation == _generation) {
        setState(() => _loadingMore = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final first = ref.watch(activityPageProvider(_groupId));
    // A reload keeps the page it had; a failed one says so in a snack bar.
    if (first.value case final page?) return _list(context, [page, ..._older]);
    return switch (first) {
      AsyncError(:final error) => ErrorView(
        error: error,
        onRetry: () => ref.invalidate(activityPageProvider(_groupId)),
      ),
      _ => const Center(child: CircularProgressIndicator()),
    };
  }

  Widget _list(BuildContext context, List<ActivityPageResponse> pages) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.extension<SchplittColors>()!;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final data = widget.data;
    final names = ActivityNames(
      l10n: l10n,
      group: data.group,
      members: data.members,
      categories: data.categories,
      minorUnits: data.minorUnits,
      locale: locale,
    );
    pages.forEach(names.learn);
    final seen = <int>{};
    final lines = [
      for (final page in pages)
        for (final activity in page.activities)
          if (seen.add(activity.id)) describeActivity(names, activity),
    ];
    final next = pages.last.nextCursor;
    final muted = theme.textTheme.bodyMedium?.copyWith(color: colors.muted);
    final time = DateFormat.Hm(locale);
    final thisYear = DateTime.now().year;

    final children = <Widget>[];
    String? day;
    for (final line in lines) {
      final lineDay = isoDay(line.at);
      if (lineDay != day) {
        day = lineDay;
        children.add(
          Padding(
            padding: const EdgeInsets.fromLTRB(0, 16, 0, 4),
            child: Text(
              dayLabel(lineDay, locale, currentYear: thisYear),
              style: theme.textTheme.titleSmall?.copyWith(color: colors.muted),
            ),
          ),
        );
      }
      children.add(
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(line.headline, style: theme.textTheme.titleMedium),
              if (line.summary case final summary?) Text(summary, style: muted),
              for (final change in line.changes)
                Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(text: '${change.label}: ', style: muted),
                      TextSpan(
                        text: change.before,
                        style: muted?.copyWith(
                          decoration: TextDecoration.lineThrough,
                        ),
                      ),
                      const TextSpan(text: ' → '),
                      TextSpan(text: change.after),
                    ],
                  ),
                ),
              Text(
                [?line.by, time.format(line.at)].join(' · '),
                style: theme.textTheme.bodySmall?.copyWith(color: colors.muted),
              ),
            ],
          ),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _refresh,
      child: ReadableWidth(
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
          children: [
            if (lines.isEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 24),
                child: Text(l10n.activityEmpty, style: muted),
              ),
            ...children,
            if (_moreError case final error?)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  apiFailureMessage(l10n, error),
                  style: TextStyle(color: theme.colorScheme.error),
                ),
              ),
            if (next != null)
              Padding(
                padding: const EdgeInsets.only(top: 16),
                child: OutlinedButton(
                  onPressed: _loadingMore ? null : () => _loadMore(next),
                  child: Text(l10n.activityLoadMore),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
