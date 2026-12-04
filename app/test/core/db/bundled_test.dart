import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:schplitt/core/db/bundled.dart';

/// The app ships what the server has; these read the server's sources.
void main() {
  test("the currencies are the server's", () {
    final source = File('../server/crates/domain/src/currency.rs')
        .readAsStringSync();
    final table = source.substring(source.indexOf('const CURRENCIES'));
    final server = {
      for (final match in RegExp(
        r'\("([A-Z]{3})", (\d)\)',
      ).allMatches(table.substring(0, table.indexOf('];'))))
        match[1]!: int.parse(match[2]!),
    };
    expect(bundledCurrencies, server);
  });

  test("the built-in categories are the server's", () {
    final source = File(
      '../server/migrations/20261029221843_initial_schema.sql',
    ).readAsStringSync();
    final server = {
      for (final match in RegExp(
        r"\('(00000000-0000-7000-8000-[0-9a-f]{12})', '(\w+)'\)",
      ).allMatches(source))
        match[2]!: match[1]!,
    };
    expect(builtInCategoryIds, server);
  });
}
