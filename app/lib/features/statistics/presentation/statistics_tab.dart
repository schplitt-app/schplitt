import 'dart:math';

import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:schplitt/core/db/app_database.dart';
import 'package:schplitt/core/format/dates.dart';
import 'package:schplitt/core/format/money.dart';
import 'package:schplitt/core/layout/adaptive_shell.dart';
import 'package:schplitt/core/theme/app_theme.dart';
import 'package:schplitt/core/theme/schplitt_colors.dart';
import 'package:schplitt/features/categories/domain/category_filter.dart';
import 'package:schplitt/features/entries/data/entries_repository.dart';
import 'package:schplitt/features/entries/domain/periods.dart';
import 'package:schplitt/features/entries/presentation/filter_fields.dart';
import 'package:schplitt/features/entries/presentation/form_parts.dart';
import 'package:schplitt/features/entries/presentation/labels.dart';
import 'package:schplitt/features/statistics/domain/periods.dart';
import 'package:schplitt/features/statistics/domain/statistics.dart';
import 'package:schplitt/l10n/app_localizations.dart';

/// Where the group's money went (ADR 0006), added up on the device from
/// the stored expenses, so it works offline (ADR 0006).
class StatisticsTab extends StatefulWidget {
  const StatisticsTab({
    required this.data,
    required this.entries,
    required this.onRefresh,
    super.key,
  });

  final EntryFormData data;
  final List<Entry> entries;
  final Future<void> Function() onRefresh;

  @override
  State<StatisticsTab> createState() => _StatisticsTabState();
}

class _StatisticsTabState extends State<StatisticsTab> {
  StatisticsFilter _filter = const StatisticsFilter();

  /// The period picked; `null` for dates of the user's own.
  Period? _period = Period.all;

  GroupRow get _group => widget.data.group;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final data = widget.data;
    final currency = _group.baseCurrency;
    final decimals = decimalsOf(data.minorUnits, currency);
    String money(int minor) => formatMoney(minor, currency, decimals, locale);
    final categories = {for (final c in data.categories) c.id: c};
    // A category deleted meanwhile counts as no filter, and so does a
    // member the group does not know.
    var filter = switch (_filter.category) {
      OneCategory(:final id) when !categories.containsKey(id) =>
        _filter.copyWith(category: const AnyCategory()),
      _ => _filter,
    };
    final member = filter.member;
    if (member != null && !data.members.any((m) => m.id == member)) {
      filter = filter.copyWith(member: () => null);
    }
    // A period's days follow the calendar: "this month" moves on with it
    // while the tab stays open.
    if (_period case final period?) {
      final range = periodRange(period, today());
      filter = filter.copyWith(from: () => range.from, to: () => range.to);
    }
    final statistics = Statistics.of(widget.entries, filter);
    final names = MemberNames(l10n, data.members, me: _group.me);
    final mine = filter.member == _group.me;
    final paid = money(
      statistics.members
              .where((m) => m.memberId == filter.member)
              .firstOrNull
              ?.paid ??
          0,
    );
    final muted = theme.textTheme.bodyMedium?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );

    return RefreshIndicator(
      onRefresh: widget.onRefresh,
      child: ReadableWidth(
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
          children: [
            _Filters(
              filter: filter,
              period: _period,
              categories: sortedCategories(l10n, data.categories),
              // Placeholders count like everyone; members who left come
              // last.
              members: [
                for (final m in data.current) (m.id, names.who(m.id)),
                for (final m in data.members)
                  if (m.removed) (m.id, names.who(m.id)),
              ],
              onMember: (member) => setState(
                () => _filter = _filter.copyWith(member: () => member),
              ),
              onPeriod: (period, from, to) => setState(() {
                _period = period;
                _filter = _filter.copyWith(from: () => from, to: () => to);
              }),
              onCategory: (category) => setState(
                () => _filter = _filter.copyWith(category: category),
              ),
            ),
            const SizedBox(height: 24),
            Text(switch (filter.member) {
              null => l10n.statsTotalGroup,
              _ when mine => l10n.statsTotalMe,
              final member => l10n.statsTotalMember(names.name(member)),
            }, style: muted),
            Text(
              money(statistics.total),
              style: weighted(theme.textTheme.displaySmall!, FontWeight.w700),
            ),
            if (filter.member case final member?)
              Text(
                mine
                    ? l10n.statsPaidMe(paid)
                    : l10n.statsPaidMember(names.name(member), paid),
                style: muted,
              ),
            if (statistics.estimated) ...[
              const SizedBox(height: 4),
              Text(l10n.balancesEstimated, style: muted),
            ],
            if (statistics.total == 0) ...[
              const SizedBox(height: 16),
              Text(
                filter.narrows ? l10n.statsNoneMatch : l10n.statsEmpty,
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ] else ...[
              const SizedBox(height: 32),
              Text(
                l10n.statsCategoriesTitle,
                style: theme.textTheme.titleMedium,
              ),
              const SizedBox(height: 12),
              CategoryBars(
                sums: statistics.categories,
                total: statistics.total,
                name: (id) => categoryName(l10n, categories[id]),
                icon: (id) => categoryIcon(categories[id]),
                money: money,
                locale: locale,
              ),
              const SizedBox(height: 32),
              Text(l10n.statsMonthsTitle, style: theme.textTheme.titleMedium),
              const SizedBox(height: 12),
              MonthChart(
                months: fillMonths(statistics.months, filter, today()),
                money: money,
                axis: (minor) => axisMoney(
                  minor,
                  currency: currency,
                  decimals: decimals,
                  locale: locale,
                ),
                locale: locale,
              ),
              if (filter.member == null) ...[
                const SizedBox(height: 32),
                Text(
                  l10n.statsMembersTitle,
                  style: theme.textTheme.titleMedium,
                ),
                const SizedBox(height: 4),
                Text(l10n.statsMembersHint, style: muted),
                const SizedBox(height: 12),
                MemberBars(
                  sums: _inMemberOrder(statistics.members),
                  name: names.who,
                  money: money,
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }

  /// The user first, then the others by name; members who left after them.
  List<MemberSum> _inMemberOrder(List<MemberSum> sums) {
    final order = [for (final m in widget.data.current) m.id];
    int rank(String id) {
      final index = order.indexOf(id);
      return index == -1 ? order.length : index;
    }

    return [...sums]..sort((a, b) => rank(a.memberId) - rank(b.memberId));
  }
}

/// Whose spending, which period, which category.
class _Filters extends StatelessWidget {
  const _Filters({
    required this.filter,
    required this.period,
    required this.categories,
    required this.members,
    required this.onMember,
    required this.onPeriod,
    required this.onCategory,
  });

  final StatisticsFilter filter;
  final Period? period;
  final List<CategoryRow> categories;

  /// ID and name of each member to choose, in order.
  final List<(String, String)> members;

  /// A member's ID, or `null` for the whole group.
  final ValueChanged<String?> onMember;
  final void Function(Period? period, String? from, String? to) onPeriod;
  final ValueChanged<CategoryFilter> onCategory;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DropdownButtonFormField<String?>(
          isExpanded: true,
          initialValue: filter.member,
          decoration: InputDecoration(labelText: l10n.statsScope),
          onChanged: onMember,
          items: [
            DropdownMenuItem(child: Text(l10n.statsScopeGroup)),
            for (final (id, name) in members)
              DropdownMenuItem(
                value: id,
                child: Text(name, overflow: TextOverflow.ellipsis),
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
          onChanged: onCategory,
        ),
      ],
    );
  }
}

/// The part of [total] in whole percent, e.g. "38 %"; "<1 %" for a sliver.
String percentOf(int amount, int total, String locale) {
  final format = NumberFormat.percentPattern(locale);
  if (total <= 0) return format.format(0);
  final share = amount / total;
  return share > 0 && share < 0.005
      ? '<${format.format(0.01)}'
      : format.format(share);
}

/// An axis tick: "250 €" for whole amounts, "12,50 €" otherwise. Exact,
/// since only integers are divided.
String axisMoney(
  int minor, {
  required String currency,
  required int decimals,
  required String locale,
}) {
  final scale = pow(10, decimals).toInt();
  return minor % scale == 0
      ? formatMoney(minor ~/ scale, currency, 0, locale)
      : formatMoney(minor, currency, decimals, locale);
}

/// A bar of [fraction] of the width, rounded at its end; at least a sliver
/// for any sum above zero.
class _Bar extends StatelessWidget {
  const _Bar({required this.fraction, required this.color});

  final double fraction;
  final Color color;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 12,
    child: LayoutBuilder(
      builder: (context, constraints) => Align(
        alignment: AlignmentDirectional.centerStart,
        child: Container(
          width: fraction <= 0
              ? 0
              : max(2, constraints.maxWidth * fraction.clamp(0, 1)),
          decoration: BoxDecoration(
            color: color,
            borderRadius: const BorderRadiusDirectional.horizontal(
              end: Radius.circular(4),
            ).resolve(Directionality.of(context)),
          ),
        ),
      ),
    ),
  );
}

/// Ranked bars in one hue: the length compares, the figures beside them
/// read exactly.
class CategoryBars extends StatelessWidget {
  const CategoryBars({
    required this.sums,
    required this.total,
    required this.name,
    required this.icon,
    required this.money,
    required this.locale,
    super.key,
  });

  /// Largest first.
  final List<CategorySum> sums;
  final int total;
  final String Function(String? id) name;
  final IconData Function(String? id) icon;
  final String Function(int minor) money;
  final String locale;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.extension<SchplittColors>()!;
    final largest = sums.isEmpty ? 1 : max(1, sums.first.amount);
    return Column(
      children: [
        for (final sum in sums)
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: MergeSemantics(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Icon(
                        icon(sum.categoryId),
                        size: 20,
                        color: colors.accent,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          name(sum.categoryId),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        money(sum.amount),
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                      SizedBox(
                        width: 52,
                        child: Text(
                          percentOf(sum.amount, total, locale),
                          textAlign: TextAlign.end,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colors.muted,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  ExcludeSemantics(
                    child: _Bar(
                      fraction: sum.amount / largest,
                      color: colors.series1,
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// What each member paid and their share, two series with a legend; every
/// bar has its figure beside it.
class MemberBars extends StatelessWidget {
  const MemberBars({
    required this.sums,
    required this.name,
    required this.money,
    super.key,
  });

  final List<MemberSum> sums;
  final String Function(String id) name;
  final String Function(int minor) money;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.extension<SchplittColors>()!;
    final largest = max(
      1,
      sums.fold(0, (m, sum) => max(m, max(sum.paid, sum.share))),
    );
    final series = [
      (l10n.statsPaid, colors.series1, (MemberSum s) => s.paid),
      (l10n.statsShare, colors.series2, (MemberSum s) => s.share),
    ];
    final muted = theme.textTheme.bodySmall?.copyWith(color: colors.muted);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ExcludeSemantics(
          child: Wrap(
            spacing: 20,
            children: [
              for (final (label, color, _) in series)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 12,
                      height: 12,
                      decoration: BoxDecoration(
                        color: color,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(label, style: muted),
                  ],
                ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        for (final sum in sums)
          Padding(
            padding: const EdgeInsets.only(bottom: 20),
            child: MergeSemantics(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    name(sum.memberId),
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleSmall,
                  ),
                  const SizedBox(height: 6),
                  for (final (label, color, value) in series)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Row(
                        children: [
                          SizedBox(width: 64, child: Text(label, style: muted)),
                          Expanded(
                            child: ExcludeSemantics(
                              child: _Bar(
                                fraction: value(sum) / largest,
                                color: color,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Text(
                            money(value(sum)),
                            style: theme.textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// Spending per month as columns in one hue, on a scale with a few whole
/// ticks. Tapping a month names its sum above the chart; screen readers
/// get every month with its sum.
class MonthChart extends StatefulWidget {
  const MonthChart({
    required this.months,
    required this.money,
    required this.axis,
    required this.locale,
    super.key,
  });

  /// Oldest first, months without spending included.
  final List<MonthSum> months;
  final String Function(int minor) money;
  final String Function(int minor) axis;
  final String locale;

  @override
  State<MonthChart> createState() => _MonthChartState();
}

class _MonthChartState extends State<MonthChart> {
  /// The month shown above the chart; the latest unless one is tapped.
  String? _selected;

  static const _plotHeight = 180.0;
  static const _axisWidth = 64.0;
  static const _maxBar = 24.0;
  static const _labelHeight = 24.0;

  /// Room one month label needs.
  static const _labelWidth = 56.0;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.extension<SchplittColors>()!;
    final months = widget.months;
    if (months.isEmpty) return const SizedBox.shrink();
    final short = DateFormat('MMM yy', widget.locale);
    final long = DateFormat.yMMMM(widget.locale);
    String named(MonthSum month, DateFormat format) =>
        format.format(parseDay('${month.month}-01'));
    final selected =
        months.where((m) => m.month == _selected).firstOrNull ?? months.last;
    final (top, step) = niceScale(months.map((m) => m.amount).reduce(max));
    final ticks = [for (var tick = 0; tick <= top; tick += step) tick];
    final label = theme.textTheme.bodySmall?.copyWith(color: colors.muted);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ExcludeSemantics(
          child: Text(
            l10n.statsMonthAmount(
              named(selected, long),
              widget.money(selected.amount),
            ),
            style: theme.textTheme.titleSmall,
          ),
        ),
        const SizedBox(height: 12),
        LayoutBuilder(
          builder: (context, constraints) {
            final plotWidth = constraints.maxWidth - _axisWidth;
            final bar = min(_maxBar, plotWidth / months.length * 0.6);
            // Every month's label if they fit, otherwise every second …
            final every =
                (months.length / max(1, (plotWidth / _labelWidth).floor()))
                    .ceil();
            double y(int tick) => _plotHeight * tick / top;
            return SizedBox(
              height: _plotHeight + _labelHeight,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // The scale, recessive: ticks and their amounts.
                  ExcludeSemantics(
                    child: SizedBox(
                      width: _axisWidth,
                      height: _plotHeight,
                      child: Stack(
                        // Each amount sits centred on its line, so the
                        // top and bottom ones reach past the plot.
                        clipBehavior: Clip.none,
                        children: [
                          for (final tick in ticks)
                            Positioned(
                              right: 8,
                              bottom: y(tick) - 8,
                              child: Text(widget.axis(tick), style: label),
                            ),
                        ],
                      ),
                    ),
                  ),
                  Expanded(
                    child: Stack(
                      // The top line lies on the edge of the plot.
                      clipBehavior: Clip.none,
                      children: [
                        for (final tick in ticks)
                          Positioned(
                            left: 0,
                            right: 0,
                            bottom: _labelHeight + y(tick),
                            child: Container(
                              height: 1,
                              color: tick == 0 ? colors.muted : colors.line,
                            ),
                          ),
                        Row(
                          children: [
                            for (final (index, month) in months.indexed)
                              Expanded(
                                child: _MonthColumn(
                                  height: month.amount <= 0
                                      ? 0
                                      : max(2, y(month.amount)),
                                  width: bar,
                                  color: month == selected
                                      ? colors.series1
                                      : colors.series1.withValues(alpha: 0.55),
                                  label: index % every == 0
                                      ? named(month, short)
                                      : null,
                                  labelStyle: label,
                                  description: l10n.statsMonthAmount(
                                    named(month, long),
                                    widget.money(month.amount),
                                  ),
                                  selected: month == selected,
                                  onTap: () =>
                                      setState(() => _selected = month.month),
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ],
    );
  }
}

/// One month: its column, rounded at the top, and maybe its name below.
class _MonthColumn extends StatelessWidget {
  const _MonthColumn({
    required this.height,
    required this.width,
    required this.color,
    required this.label,
    required this.labelStyle,
    required this.description,
    required this.selected,
    required this.onTap,
  });

  final double height;
  final double width;
  final Color color;
  final String? label;
  final TextStyle? labelStyle;

  /// The month with its sum, for screen readers.
  final String description;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    label: description,
    excludeSemantics: true,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Column(
        children: [
          SizedBox(
            height: _MonthChartState._plotHeight,
            child: Align(
              alignment: Alignment.bottomCenter,
              child: Container(
                width: width,
                height: height,
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(4),
                  ),
                ),
              ),
            ),
          ),
          SizedBox(
            height: _MonthChartState._labelHeight,
            child: label == null
                ? null
                : Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      label!,
                      maxLines: 1,
                      softWrap: false,
                      overflow: TextOverflow.visible,
                      style: labelStyle,
                    ),
                  ),
          ),
        ],
      ),
    ),
  );
}

/// The top of a scale for values up to [largest] (minor units) and its
/// step: about four ticks of 1, 2 or 5 times a power of ten.
(int top, int step) niceScale(int largest, {int ticks = 4}) {
  if (largest <= 0) return (ticks, 1);
  final raw = largest / ticks;
  var magnitude = 1;
  while (magnitude * 10 <= raw) {
    magnitude *= 10;
  }
  final step = [
    1,
    2,
    5,
    10,
  ].map((m) => m * magnitude).firstWhere((s) => s >= raw);
  return ((largest / step).ceil() * step, step);
}
