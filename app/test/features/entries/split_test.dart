import 'package:flutter_test/flutter_test.dart';
import 'package:schplitt/features/entries/domain/split.dart';

// The web app's split.test.ts, so both preview splits alike.
void main() {
  const a = '00000000-0000-7000-8000-00000000000a';
  const b = '00000000-0000-7000-8000-00000000000b';
  const c = '00000000-0000-7000-8000-00000000000c';

  group('parseValue', () {
    test('reads weights as whole numbers from one', () {
      expect(parseValue(SplitKind.shares, '2', 2, 'de'), 2);
      expect(parseValue(SplitKind.shares, ' 1 ', 2, 'de'), 1);
      expect(parseValue(SplitKind.shares, '0', 2, 'de'), isNull);
      expect(parseValue(SplitKind.shares, '1,5', 2, 'de'), isNull);
      expect(parseValue(SplitKind.shares, '4294967296', 2, 'de'), isNull);
      expect(parseValue(SplitKind.shares, '4294967295', 2, 'de'), 4294967295);
    });

    test('reads percentages as basis points', () {
      expect(parseValue(SplitKind.percent, '33,33', 2, 'de'), 3333);
      expect(parseValue(SplitKind.percent, '50', 2, 'en'), 5000);
      expect(parseValue(SplitKind.percent, '100', 2, 'en'), 10000);
      expect(parseValue(SplitKind.percent, '100,01', 2, 'de'), isNull);
      expect(parseValue(SplitKind.percent, '33,333', 2, 'de'), isNull);
    });

    test('reads exact amounts in minor units of the currency', () {
      expect(parseValue(SplitKind.exact, '12,30', 2, 'de'), 1230);
      expect(parseValue(SplitKind.exact, '500', 0, 'de'), 500);
      expect(parseValue(SplitKind.exact, '0', 2, 'de'), isNull);
    });
  });

  group('previewSplit', () {
    test('splits equally without values', () {
      final preview = previewSplit(
        SplitKind.equal,
        100,
        [(member: b, value: ''), (member: a, value: '7')],
        2,
        'de',
      ) as SplitOk;
      expect(preview.shares, {b: 50, a: 50});
      expect(preview.values, {b: null, a: null});
    });

    test('splits by weights and sends them along', () {
      final preview = previewSplit(
        SplitKind.shares,
        9000,
        [(member: a, value: '2'), (member: b, value: '1')],
        2,
        'de',
      ) as SplitOk;
      expect(preview.shares, {a: 6000, b: 3000});
      expect(preview.values, {a: 2, b: 1});
    });

    test('says how many percent are still open', () {
      final open = previewSplit(
        SplitKind.percent,
        100,
        [
          (member: a, value: '33,33'),
          (member: b, value: '33,33'),
          (member: c, value: '33,33'),
        ],
        2,
        'de',
      );
      expect(open, isA<SumMismatch>().having((p) => p.missing, 'missing', 1));
      final done = previewSplit(
        SplitKind.percent,
        100,
        [
          (member: a, value: '33,33'),
          (member: b, value: '33,33'),
          (member: c, value: '33,34'),
        ],
        2,
        'de',
      ) as SplitOk;
      expect(done.shares.values, [33, 33, 34]);
    });

    test('counts empty fields as nothing while percentages are open', () {
      expect(
        previewSplit(
          SplitKind.percent,
          100,
          [(member: a, value: '50'), (member: b, value: '')],
          2,
          'de',
        ),
        isA<SumMismatch>().having((p) => p.missing, 'missing', 5000),
      );
      // Complete without the empty field, which still needs a value.
      expect(
        previewSplit(
          SplitKind.percent,
          100,
          [(member: a, value: '100'), (member: b, value: '')],
          2,
          'de',
        ),
        isA<InvalidValues>().having((p) => p.members, 'members', [b]),
      );
    });

    test('names values that are no numbers before the sum', () {
      expect(
        previewSplit(
          SplitKind.exact,
          100,
          [(member: a, value: 'abc'), (member: b, value: '1')],
          2,
          'de',
        ),
        isA<InvalidValues>().having((p) => p.members, 'members', [a]),
      );
    });

    test('says how much of the amount exact shares leave open', () {
      SplitPreview exact(String second) => previewSplit(
        SplitKind.exact,
        9000,
        [(member: a, value: '30'), (member: b, value: second)],
        2,
        'de',
      );
      expect(
        exact('50'),
        isA<SumMismatch>().having((p) => p.missing, 'missing', 1000),
      );
      expect(
        exact('70'),
        isA<SumMismatch>().having((p) => p.missing, 'missing', -1000),
      );
      expect(exact('60'), isA<SplitOk>());
    });

    test('needs a positive value for everyone who shares', () {
      expect(
        previewSplit(
          SplitKind.percent,
          100,
          [(member: a, value: '100'), (member: b, value: '0')],
          2,
          'de',
        ),
        isA<ZeroValues>().having((p) => p.members, 'members', [b]),
      );
    });

    test('needs someone to share', () {
      expect(
        previewSplit(SplitKind.equal, 100, [], 2, 'de'),
        isA<NoParticipants>(),
      );
    });
  });

  group('fillOpen', () {
    List<SplitField> open(List<String> values) => [
      for (final value in values) (value: value, locked: false),
    ];
    List<String> fill(SplitKind method, int? amount, List<SplitField> fields) =>
        fillOpen(method, amount, fields, 2, 'de');

    test('splits equally to begin with', () {
      expect(equalParts(500, 3), [167, 167, 166]);
      expect(fill(SplitKind.shares, 100, open(['', ''])), ['1', '1']);
      expect(fill(SplitKind.percent, 100, open(['', '', ''])), [
        '33,34',
        '33,33',
        '33,33',
      ]);
      expect(
        fillOpen(SplitKind.percent, 100, open(['', '', '', '']), 2, 'en'),
        ['25', '25', '25', '25'],
      );
      expect(fill(SplitKind.exact, 1000, open(['9', '', ''])), [
        '3,34',
        '3,33',
        '3,33',
      ]);
    });

    test('shares out what the locked values leave', () {
      expect(
        fill(SplitKind.percent, null, [
          (value: '40', locked: true),
          ...open(['', '']),
        ]),
        ['40', '30', '30'],
      );
      expect(
        fill(SplitKind.exact, 1000, [
          ...open(['1']),
          (value: '6,50', locked: true),
          ...open(['1']),
        ]),
        ['1,75', '6,50', '1,75'],
      );
      expect(
        fill(SplitKind.shares, null, [
          (value: '3', locked: true),
          ...open(['7']),
        ]),
        ['3', '1'],
      );
    });

    test('leaves nothing for the open values when the locked take all', () {
      expect(
        fillOpen(
          SplitKind.exact,
          100,
          [
            (value: '120', locked: true),
            ...open(['5']),
          ],
          0,
          'de',
        ),
        ['120', '0'],
      );
      expect(
        fill(SplitKind.percent, null, [
          (value: '70', locked: true),
          (value: '30', locked: true),
          ...open(['5']),
        ]),
        ['70', '30', '0'],
      );
    });

    test('counts an empty or zero locked value as nothing', () {
      expect(
        fill(SplitKind.percent, null, [
          (value: '', locked: true),
          ...open(['', '']),
        ]),
        ['', '50', '50'],
      );
      expect(
        fill(SplitKind.exact, 500, [
          (value: '0,00', locked: true),
          ...open(['', '']),
        ]),
        ['0,00', '2,50', '2,50'],
      );
    });

    test('changes nothing for equal or while a locked value is invalid', () {
      expect(fill(SplitKind.equal, 500, open(['x', ''])), ['x', '']);
      expect(
        fill(SplitKind.percent, null, [
          (value: 'x', locked: true),
          ...open(['7']),
        ]),
        ['x', '7'],
      );
    });

    test('empties open amounts without an amount', () {
      expect(
        fill(SplitKind.exact, null, [
          (value: '2', locked: true),
          ...open(['7']),
        ]),
        ['2', ''],
      );
    });

    test('adds up to what it splits, as the form checks', () {
      for (final count in [1, 2, 3, 6, 7]) {
        final blank = open(List.filled(count, ''));
        for (final method in [SplitKind.percent, SplitKind.exact]) {
          final participants = [
            for (final (index, value) in fill(method, 1001, blank).indexed)
              (member: 'm$index', value: value),
          ];
          expect(
            previewSplit(method, 1001, participants, 2, 'de'),
            isA<SplitOk>(),
          );
        }
      }
    });
  });
}
