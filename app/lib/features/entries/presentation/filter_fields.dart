import 'package:material_ui/material_ui.dart';
import 'package:schplitt/core/db/app_database.dart';
import 'package:schplitt/core/format/dates.dart';
import 'package:schplitt/features/categories/domain/category_filter.dart';
import 'package:schplitt/features/entries/domain/periods.dart';
import 'package:schplitt/features/entries/presentation/labels.dart';
import 'package:schplitt/l10n/app_localizations.dart';

/// A period to choose, or dates of the user's own in a date picker; for
/// the list of entries and the statistics.
class PeriodField extends StatefulWidget {
  const PeriodField({
    required this.period,
    required this.from,
    required this.to,
    required this.onChanged,
    super.key,
  });

  /// The period chosen; `null` for dates of the user's own. Kept apart
  /// from the dates, since some periods share them on some days.
  final Period? period;

  /// ISO days, both included; `null` for an open end.
  final String? from;
  final String? to;

  /// The period chosen (`null` for dates of the user's own) and its days.
  final void Function(Period? period, String? from, String? to) onChanged;

  @override
  State<PeriodField> createState() => _PeriodFieldState();
}

class _PeriodFieldState extends State<PeriodField> {
  /// Counts cancelled date pickers: a new key resets the field, which
  /// otherwise keeps showing the custom item.
  int _cancelled = 0;

  void _pick(Period period) {
    final range = periodRange(period, today());
    widget.onChanged(period, range.from, range.to);
  }

  Future<void> _pickDates() async {
    final from = widget.from;
    final to = widget.to;
    final now = DateTime.now();
    final range = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2000),
      lastDate: DateTime(now.year + 5),
      initialDateRange: from == null || to == null
          ? null
          : DateTimeRange(start: parseDay(from), end: parseDay(to)),
    );
    if (!mounted) return;
    if (range == null) {
      // The field shows what was picked last; show the period again.
      setState(() => _cancelled++);
      return;
    }
    widget.onChanged(null, isoDay(range.start), isoDay(range.end));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final from = widget.from;
    final to = widget.to;
    final custom = widget.period == null && (from != null || to != null)
        ? l10n.periodRange(
            from == null ? '…' : dayLabel(from, locale),
            to == null ? '…' : dayLabel(to, locale),
          )
        : l10n.periodCustom;

    // `null` stands for the user's own dates; choosing it again opens the
    // date picker again.
    return DropdownButtonFormField<Period?>(
      key: ValueKey(_cancelled),
      isExpanded: true,
      initialValue: widget.period,
      decoration: InputDecoration(labelText: l10n.filterPeriod),
      onChanged: (value) => value == null ? _pickDates() : _pick(value),
      items: [
        for (final period in Period.values)
          DropdownMenuItem(
            value: period,
            child: Text(switch (period) {
              Period.all => l10n.periodAll,
              Period.thisMonth => l10n.periodThisMonth,
              Period.lastMonth => l10n.periodLastMonth,
              Period.thisYear => l10n.periodThisYear,
              Period.lastYear => l10n.periodLastYear,
              Period.last12Months => l10n.periodLast12Months,
            }),
          ),
        DropdownMenuItem(child: Text(custom, overflow: TextOverflow.ellipsis)),
      ],
    );
  }
}

/// Any category, none, or one of [categories].
class CategoryField extends StatelessWidget {
  const CategoryField({
    required this.value,
    required this.categories,
    required this.onChanged,
    super.key,
  });

  final CategoryFilter value;

  /// In the order to show.
  final List<CategoryRow> categories;
  final ValueChanged<CategoryFilter> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return DropdownButtonFormField<CategoryFilter>(
      isExpanded: true,
      initialValue: value,
      decoration: InputDecoration(labelText: l10n.filterCategory),
      onChanged: (value) => onChanged(value ?? const AnyCategory()),
      items: [
        DropdownMenuItem(
          value: const AnyCategory(),
          child: Text(l10n.filterCategoryAny),
        ),
        DropdownMenuItem(
          value: const NoCategory(),
          child: Text(l10n.categoryNone),
        ),
        for (final category in categories)
          DropdownMenuItem(
            value: OneCategory(category.id),
            child: Row(
              children: [
                Icon(categoryIcon(category), size: 20),
                const SizedBox(width: 12),
                Flexible(
                  child: Text(
                    categoryName(l10n, category),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
