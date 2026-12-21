import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:schplitt/core/db/app_database.dart';
import 'package:schplitt/core/db/bundled.dart';
import 'package:schplitt/features/categories/domain/category_icons.dart';
import 'package:schplitt/features/entries/presentation/labels.dart';

void main() {
  test('are those of api/category-icons.json, in its order', () {
    final shared = jsonDecode(
      File('../api/category-icons.json').readAsStringSync(),
    ) as Map<String, Object?>;
    expect(categoryIcons.keys.toList(), shared['icons']);
    expect(builtInCategoryIcons.keys, builtInCategoryIds.keys);
    expect(categoryIcons.keys, containsAll(builtInCategoryIcons.values));
  });

  test('a category shows its own icon, unknown ones as a tag', () {
    CategoryRow own(String? icon) =>
        CategoryRow(id: 'c', groupId: 'g', name: 'Ski', icon: icon, version: 1);
    expect(categoryIcon(own('ski')), Icons.downhill_skiing_outlined);
    expect(categoryIcon(own('rocket')), Icons.label_outline);
    expect(categoryIcon(own(null)), Icons.label_outline);
    const groceries = CategoryRow(
      id: 'g1',
      groupId: 'g',
      key: 'groceries',
      version: 1,
    );
    expect(categoryIcon(groceries), Icons.shopping_basket_outlined);
  });
}
