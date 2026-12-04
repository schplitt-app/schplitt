import 'package:material_ui/material_ui.dart';

/// Schplitt's colour tokens, the same as the web app's (`web/src/app.css`).
///
/// Who gets money back is jade ([gets]), who owes is raspberry ([owes]);
/// balances always say it in words or signs as well, never by colour alone.
@immutable
class SchplittColors extends ThemeExtension<SchplittColors> {
  const SchplittColors({
    required this.paper,
    required this.surface,
    required this.sunken,
    required this.ink,
    required this.muted,
    required this.line,
    required this.accent,
    required this.accentInk,
    required this.accentSoft,
    required this.gets,
    required this.owes,
    required this.danger,
    required this.series1,
    required this.series2,
  });

  static const light = SchplittColors(
    paper: Color(0xFFFBFBF8),
    surface: Color(0xFFFFFFFF),
    sunken: Color(0xFFF1F3EF),
    ink: Color(0xFF1D2321),
    muted: Color(0xFF5F6863),
    line: Color(0xFFDDE1DC),
    accent: Color(0xFF1F6F5C),
    accentInk: Color(0xFFFFFFFF),
    accentSoft: Color(0xFFE2F0EB),
    gets: Color(0xFF1F6F5C),
    owes: Color(0xFFB4436C),
    danger: Color(0xFFB3261E),
    series1: Color(0xFF2A78D6),
    series2: Color(0xFFEB6834),
  );

  static const dark = SchplittColors(
    paper: Color(0xFF121614),
    surface: Color(0xFF1A1F1D),
    sunken: Color(0xFF0D100F),
    ink: Color(0xFFE8ECE9),
    muted: Color(0xFFA3ACA7),
    line: Color(0xFF2E3532),
    accent: Color(0xFF5CC3A4),
    accentInk: Color(0xFF0D1A16),
    accentSoft: Color(0xFF1D3A31),
    gets: Color(0xFF5CC3A4),
    owes: Color(0xFFE7799F),
    danger: Color(0xFFF2827A),
    series1: Color(0xFF3987E5),
    series2: Color(0xFFD95926),
  );

  /// The page background.
  final Color paper;

  /// Cards, sheets and fields.
  final Color surface;

  /// Hovered or pressed rows, wells.
  final Color sunken;

  final Color ink;
  final Color muted;
  final Color line;
  final Color accent;

  /// Text and icons on [accent].
  final Color accentInk;
  final Color accentSoft;
  final Color gets;
  final Color owes;
  final Color danger;

  /// Chart series, in this order; never jade or raspberry, which mean
  /// gets and owes.
  final Color series1;
  final Color series2;

  static SchplittColors of(BuildContext context) =>
      Theme.of(context).extension<SchplittColors>()!;

  @override
  SchplittColors copyWith({
    Color? paper,
    Color? surface,
    Color? sunken,
    Color? ink,
    Color? muted,
    Color? line,
    Color? accent,
    Color? accentInk,
    Color? accentSoft,
    Color? gets,
    Color? owes,
    Color? danger,
    Color? series1,
    Color? series2,
  }) {
    return SchplittColors(
      paper: paper ?? this.paper,
      surface: surface ?? this.surface,
      sunken: sunken ?? this.sunken,
      ink: ink ?? this.ink,
      muted: muted ?? this.muted,
      line: line ?? this.line,
      accent: accent ?? this.accent,
      accentInk: accentInk ?? this.accentInk,
      accentSoft: accentSoft ?? this.accentSoft,
      gets: gets ?? this.gets,
      owes: owes ?? this.owes,
      danger: danger ?? this.danger,
      series1: series1 ?? this.series1,
      series2: series2 ?? this.series2,
    );
  }

  @override
  SchplittColors lerp(SchplittColors? other, double t) {
    if (other == null) return this;
    Color mix(Color a, Color b) => Color.lerp(a, b, t)!;
    return SchplittColors(
      paper: mix(paper, other.paper),
      surface: mix(surface, other.surface),
      sunken: mix(sunken, other.sunken),
      ink: mix(ink, other.ink),
      muted: mix(muted, other.muted),
      line: mix(line, other.line),
      accent: mix(accent, other.accent),
      accentInk: mix(accentInk, other.accentInk),
      accentSoft: mix(accentSoft, other.accentSoft),
      gets: mix(gets, other.gets),
      owes: mix(owes, other.owes),
      danger: mix(danger, other.danger),
      series1: mix(series1, other.series1),
      series2: mix(series2, other.series2),
    );
  }
}
