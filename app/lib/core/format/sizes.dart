import 'package:intl/intl.dart';

/// A file size as people read it: kB under a megabyte, MB above, with one
/// decimal under ten, as the web app shows it.
String formatSize(int bytes, String locale) {
  final (value, unit) = bytes < 1000000
      ? (bytes / 1000, 'kB')
      : (bytes / 1000000, 'MB');
  final format = NumberFormat.decimalPattern(locale)
    ..maximumFractionDigits = value < 10 ? 1 : 0;
  return '${format.format(value)} $unit';
}
