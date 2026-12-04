import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:schplitt/core/theme/accent_palette.dart';
import 'package:schplitt/core/theme/schplitt_colors.dart';

/// WCAG contrast ratio of two opaque colours.
double contrast(Color a, Color b) {
  final (lighter, darker) = a.computeLuminance() > b.computeLuminance()
      ? (a, b)
      : (b, a);
  return (lighter.computeLuminance() + 0.05) /
      (darker.computeLuminance() + 0.05);
}

void main() {
  for (final accent in Accent.values) {
    for (final brightness in Brightness.values) {
      test('${accent.name} keeps 4.5:1 in ${brightness.name} mode', () {
        final colors = accent.apply(
          brightness == Brightness.light
              ? SchplittColors.light
              : SchplittColors.dark,
          brightness,
        );
        expect(contrast(colors.accent, colors.accentInk), greaterThan(4.5));
        expect(contrast(colors.accent, colors.paper), greaterThan(4.5));
        expect(contrast(colors.accent, colors.surface), greaterThan(4.5));
        expect(contrast(colors.accent, colors.accentSoft), greaterThan(4.5));
      });
    }
  }

  test('jade is the theme as before', () {
    for (final (colors, brightness) in [
      (SchplittColors.light, Brightness.light),
      (SchplittColors.dark, Brightness.dark),
    ]) {
      final applied = Accent.jade.apply(colors, brightness);
      expect(applied.accent, colors.accent);
      expect(applied.accentInk, colors.accentInk);
      expect(applied.accentSoft, colors.accentSoft);
    }
  });
}
