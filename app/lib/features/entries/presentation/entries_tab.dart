import 'package:material_ui/material_ui.dart';
import 'package:schplitt/core/db/app_database.dart';
import 'package:schplitt/core/format/dates.dart';
import 'package:schplitt/core/layout/adaptive_shell.dart';
import 'package:schplitt/features/categories/domain/category_filter.dart';
import 'package:schplitt/features/entries/data/entries_repository.dart';
import 'package:schplitt/features/entries/domain/entry_filter.dart';
import 'package:schplitt/features/entries/domain/periods.dart';
import 'package:schplitt/features/entries/presentation/entry_list.dart';
import 'package:schplitt/features/entries/presentation/filter_fields.dart';
import 'package:schplitt/features/entries/presentation/form_parts.dart';
import 'package:schplitt/features/entries/presentation/labels.dart';
import 'package:schplitt/l10n/app_localizations.dart';

/// The group's expenses and payments by day, with search and filters
/// (ADR 0006) over the stored entries, so they work offline.
class EntriesTab extends StatefulWidget {
  const EntriesTab({
    required this.form,
    required this.data,
    required this.entries,
    required this.header,
    required this.onOpen,
    required this.onRefresh,
    super.key,
  });

  final EntryFormData form;
  final EntryContext data;

  /// All of the group's entries, newest first.
  final List<Entry> entries;

  /// Shown above the search, also while nothing matches.
  final List<Widget> header;
  final ValueChanged<Entry> onOpen;
  final Future<void> Function() onRefresh;

  @override
  State<EntriesTab> createState() => _EntriesTabState();
}

class _EntriesTabState extends State<EntriesTab>
    with AutomaticKeepAliveClientMixin {
  // Kept while the user looks at another tab of the group.
  @override
  bool get wantKeepAlive => true;

  final _search = TextEditingController();
  EntryFilter _filter = const EntryFilter();

  /// The period picked; `null` for dates of the user's own.
  Period? _period = Period.all;
  bool _expanded = false;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _change(EntryFilter filter) => setState(() => _filter = filter);

  void _reset() {
    _search.clear();
    setState(() {
      _filter = const EntryFilter();
      _period = Period.all;
    });
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final form = widget.form;
    final names = widget.data.names;

    // A category deleted meanwhile counts as no filter, and so does a
    // member the group does not know.
    var filter = switch (_filter.category) {
      OneCategory(:final id) when !widget.data.categories.containsKey(id) =>
        _filter.copyWith(category: const AnyCategory()),
      _ => _filter,
    };
    final member = filter.member;
    if (member != null && !form.members.any((m) => m.id == member)) {
      filter = filter.copyWith(member: () => null);
    }
    // A period's days follow the calendar: "this month" moves on with it
    // while the tab stays open.
    if (_period case final period?) {
      final range = periodRange(period, today());
      filter = filter.copyWith(from: () => range.from, to: () => range.to);
    }
    final shown = filter.apply(widget.entries);
    final muted = theme.textTheme.bodyLarge?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );

    return RefreshIndicator(
      onRefresh: widget.onRefresh,
      child: ReadableWidth(
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          // Room for both buttons below the last entry.
          padding: const EdgeInsets.only(bottom: 160),
          children: [
            ...widget.header,
            if (widget.entries.isEmpty)
              Padding(
                padding: const EdgeInsets.all(32),
                child: Text(
                  l10n.entriesEmpty,
                  textAlign: TextAlign.center,
                  style: muted,
                ),
              )
            else ...[
              _Filters(
                search: _search,
                filter: filter,
                period: _period,
                expanded: _expanded,
                categories: sortedCategories(l10n, form.categories),
                // Members who left still show while their entries do.
                members: [
                  for (final m in form.current) (m.id, names.who(m.id)),
                  for (final m in form.members)
                    if (m.removed) (m.id, names.who(m.id)),
                ],
                onToggle: () => setState(() => _expanded = !_expanded),
                onChanged: _change,
                onPeriod: (period, from, to) => setState(() {
                  _period = period;
                  _filter = _filter.copyWith(from: () => from, to: () => to);
                }),
                onReset: _reset,
              ),
              if (shown.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(32),
                  child: Text(
                    l10n.entriesNoneMatch,
                    textAlign: TextAlign.center,
                    style: muted,
                  ),
                )
              else
                ...entryListItems(
                  context,
                  shown,
                  widget.data,
                  onTap: widget.onOpen,
                ),
            ],
          ],
        ),
      ),
    );
  }
}

/// A search field and a button that shows the other filters below it.
class _Filters extends StatelessWidget {
  const _Filters({
    required this.search,
    required this.filter,
    required this.period,
    required this.expanded,
    required this.categories,
    required this.members,
    required this.onToggle,
    required this.onChanged,
    required this.onPeriod,
    required this.onReset,
  });

  final TextEditingController search;
  final EntryFilter filter;
  final Period? period;
  final bool expanded;
  final List<CategoryRow> categories;

  /// ID and name of each member to choose, in order.
  final List<(String, String)> members;
  final VoidCallback onToggle;
  final ValueChanged<EntryFilter> onChanged;
  final void Function(Period? period, String? from, String? to) onPeriod;
  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final others = filter.others;

    final toggle = Semantics(
      expanded: expanded,
      // In the accent colour: a count, not an error.
      child: Badge(
        isLabelVisible: others > 0,
        backgroundColor: theme.colorScheme.primary,
        textColor: theme.colorScheme.onPrimary,
        label: Text(
          '$others',
          semanticsLabel: l10n.entriesFiltersActive(others),
        ),
        child: expanded
            ? FilledButton.tonalIcon(
                onPressed: onToggle,
                icon: const Icon(Icons.tune),
                label: Text(l10n.entriesFilters),
              )
            : OutlinedButton.icon(
                onPressed: onToggle,
                icon: const Icon(Icons.tune),
                label: Text(l10n.entriesFilters),
              ),
      ),
    );

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: ValueListenableBuilder(
                  valueListenable: search,
                  builder: (context, value, _) => TextField(
                    controller: search,
                    maxLength: searchMax,
                    textInputAction: TextInputAction.search,
                    onChanged: (text) => onChanged(filter.copyWith(text: text)),
                    decoration: InputDecoration(
                      labelText: l10n.entriesSearch,
                      hintText: l10n.entriesSearchHint,
                      floatingLabelBehavior: FloatingLabelBehavior.never,
                      prefixIcon: const Icon(Icons.search),
                      // The limit is the server's; a counter would only
                      // distract.
                      counterText: '',
                      suffixIcon: value.text.isEmpty
                          ? null
                          : IconButton(
                              tooltip: l10n.entriesSearchClear,
                              icon: const Icon(Icons.close),
                              onPressed: () {
                                search.clear();
                                onChanged(filter.copyWith(text: ''));
                              },
                            ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              toggle,
            ],
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 200),
            alignment: Alignment.topCenter,
            child: !expanded
                ? const SizedBox(width: double.infinity)
                : Padding(
                    padding: const EdgeInsets.only(top: 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        DropdownButtonFormField<String?>(
                          isExpanded: true,
                          initialValue: filter.member,
                          decoration: InputDecoration(
                            labelText: l10n.filterMember,
                          ),
                          onChanged: (member) =>
                              onChanged(filter.copyWith(member: () => member)),
                          items: [
                            DropdownMenuItem(child: Text(l10n.filterMemberAny)),
                            for (final (id, name) in members)
                              DropdownMenuItem(
                                value: id,
                                child: Text(
                                  name,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        PeriodField(
                          period: period,
                          from: filter.from,
                          to: filter.to,
                          onChanged: onPeriod,
                        ),
                        const SizedBox(height: 16),
                        CategoryField(
                          value: filter.category,
                          categories: categories,
                          onChanged: (category) =>
                              onChanged(filter.copyWith(category: category)),
                        ),
                        if (filter.narrows) ...[
                          const SizedBox(height: 8),
                          Align(
                            alignment: AlignmentDirectional.centerStart,
                            child: TextButton(
                              onPressed: onReset,
                              child: Text(l10n.filterReset),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}
