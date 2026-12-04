import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:schplitt/core/brand/mark_geometry.dart';
import 'package:schplitt/core/brand/schplitt_mark.dart';

void main() {
  test('each half cuts out a closed part of the S', () {
    for (final half in [markFull, markShare]) {
      expect(half.hole.length, isNonZero);
      expect(half.hole.length.isEven, isTrue);
      for (final value in half.hole) {
        expect(value, inInclusiveRange(0, 64));
      }
    }
  });

  testWidgets('draws at the given size and stays out of semantics', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      const MaterialApp(home: Center(child: SchplittMark(size: 48))),
    );

    expect(tester.takeException(), isNull);
    expect(
      tester.getSize(
        find.descendant(
          of: find.byType(SchplittMark),
          matching: find.byType(CustomPaint),
        ),
      ),
      const Size.square(48),
    );
    expect(find.bySemanticsLabel(RegExp('.')), findsNothing);
    semantics.dispose();
  });
}
