import 'dart:convert';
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

  test("the default categories are the server's", () {
    final source = jsonDecode(
      File(
        '../server/crates/infrastructure/src/category_templates/default.json',
      ).readAsStringSync(),
    ) as Map<String, Object?>;
    final server = [
      for (final category in source['categories']! as List<Object?>)
        jsonEncode(category),
    ];
    expect([
      for (final category in defaultCategories)
        jsonEncode({
          'key': category.key,
          'icon': category.icon,
          'names': category.names,
        }),
    ], server);
    expect(defaultCategoryName(defaultCategories.first, 'fr'), 'Groceries');
  });
}
