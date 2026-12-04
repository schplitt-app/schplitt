// Months for the statistics, as the web app has them.

import 'dart:math';

import 'package:schplitt/features/statistics/domain/statistics.dart';

String _pad(int value) => value.toString().padLeft(2, '0');

int _monthIndex(String month) =>
    int.parse(month.substring(0, 4)) * 12 +
    int.parse(month.substring(5, 7)) -
    1;

String _monthKey(int index) =>
    '${(index ~/ 12).toString().padLeft(4, '0')}-${_pad(index % 12 + 1)}';

/// How far a chosen period may widen the months with spending, each way.
const maxWidenMonths = 12;

/// Every month from the first with spending to the last, with nothing for
/// months without. A chosen period widens the range to its start and to
/// its end (or the current month for an open end), never past the current
/// month and at most [maxWidenMonths] each way.
List<MonthSum> fillMonths(
  List<MonthSum> months,
  StatisticsFilter filter,
  String today,
) {
  if (months.isEmpty) return const [];
  final current = _monthIndex(today);
  var first = _monthIndex(months.first.month);
  var last = _monthIndex(months.last.month);
  if (filter.from case final from?) {
    first = max(min(first, _monthIndex(from)), first - maxWidenMonths);
  }
  if (filter.from != null || filter.to != null) {
    final to = filter.to;
    final end = to == null ? current : min(_monthIndex(to), current);
    last = min(max(last, end), last + maxWidenMonths);
  }
  final byMonth = {for (final sum in months) sum.month: sum};
  return [
    for (var index = first; index <= last; index++)
      byMonth[_monthKey(index)] ?? MonthSum(_monthKey(index), 0, const []),
  ];
}
