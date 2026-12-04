import 'package:intl/intl.dart';

/// [iso], a day such as "2026-11-08", as a date at midnight UTC, so no time
/// zone moves it to another day.
DateTime parseDay(String iso) {
  final [year, month, day] = iso.split('-').map(int.parse).toList();
  return DateTime.utc(year, month, day);
}

/// "Sonntag, 8. November 2026"; without the year when it is
/// [currentYear].
String dayLabel(String iso, String locale, {int? currentYear}) {
  final date = parseDay(iso);
  final format = date.year == currentYear
      ? DateFormat.MMMMEEEEd(locale)
      : DateFormat.yMMMMEEEEd(locale);
  return format.format(date);
}

/// The calendar day of [date] as ISO text, e.g. "2026-11-08".
String isoDay(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-'
    '${date.month.toString().padLeft(2, '0')}-'
    '${date.day.toString().padLeft(2, '0')}';

/// Today's ISO day in the device's time zone.
String today([DateTime Function() clock = DateTime.now]) => isoDay(clock());
