// Periods to filter by, as the web app offers them.

/// The periods offered first; anything else is chosen by its dates.
enum Period { all, thisMonth, lastMonth, thisYear, lastYear, last12Months }

String _pad(int value) => value.toString().padLeft(2, '0');

/// The first and last day of [period], seen from [today] (ISO); `null`
/// for an open end.
({String? from, String? to}) periodRange(Period period, String today) {
  final year = int.parse(today.substring(0, 4));
  final month = int.parse(today.substring(5, 7));
  String lastDay(int y, int m) =>
      '$y-${_pad(m)}-${_pad(DateTime.utc(y, m + 1, 0).day)}';
  switch (period) {
    case Period.all:
      return (from: null, to: null);
    case Period.thisMonth:
      return (from: '$year-${_pad(month)}-01', to: null);
    case Period.lastMonth:
      final (y, m) = month == 1 ? (year - 1, 12) : (year, month - 1);
      return (from: '$y-${_pad(m)}-01', to: lastDay(y, m));
    case Period.thisYear:
      return (from: '$year-01-01', to: null);
    case Period.lastYear:
      return (from: '${year - 1}-01-01', to: '${year - 1}-12-31');
    case Period.last12Months:
      // This month and the eleven before it.
      final (y, m) = month == 12 ? (year, 1) : (year - 1, month + 1);
      return (from: '$y-${_pad(m)}-01', to: null);
  }
}
