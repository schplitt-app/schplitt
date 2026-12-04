import 'package:material_ui/material_ui.dart';
import 'package:schplitt/core/theme/schplitt_colors.dart';

/// Primary colours to choose from (ADR 0004), the same as the web app's
/// (`web/src/app.css`), so change both together. Each keeps a contrast of
/// at least 4.5:1 between accent and accent ink, accent and paper, and
/// accent and accent soft, in both modes (`accent_palette_test.dart`). Not
/// raspberry: that means owes.
enum Accent {
  jade(
    light: Color(0xFF1F6F5C),
    lightSoft: Color(0xFFE2F0EB),
    dark: Color(0xFF5CC3A4),
    darkInk: Color(0xFF0D1A16),
    darkSoft: Color(0xFF1D3A31),
  ),
  ocean(
    light: Color(0xFF1D61B0),
    lightSoft: Color(0xFFE3ECF8),
    dark: Color(0xFF7DB4F0),
    darkInk: Color(0xFF0B1726),
    darkSoft: Color(0xFF1C3050),
  ),
  indigo(
    light: Color(0xFF4B4BC0),
    lightSoft: Color(0xFFE9E9FA),
    dark: Color(0xFFA6A9F6),
    darkInk: Color(0xFF14142E),
    darkSoft: Color(0xFF2C2C58),
  ),
  plum(
    light: Color(0xFF7B3FA6),
    lightSoft: Color(0xFFF1E7F8),
    dark: Color(0xFFCFA0F0),
    darkInk: Color(0xFF1E1029),
    darkSoft: Color(0xFF3D2752),
  ),
  rust(
    light: Color(0xFFA54617),
    lightSoft: Color(0xFFF8E9E1),
    dark: Color(0xFFF2A06E),
    darkInk: Color(0xFF2A1407),
    darkSoft: Color(0xFF4D2C19),
  ),
  ochre(
    light: Color(0xFF7D5C00),
    lightSoft: Color(0xFFF5EEDB),
    dark: Color(0xFFE3B54F),
    darkInk: Color(0xFF241A00),
    darkSoft: Color(0xFF45380F),
  ),
  slate(
    light: Color(0xFF4A5568),
    lightSoft: Color(0xFFE9ECF1),
    dark: Color(0xFFB0BCCD),
    darkInk: Color(0xFF151A22),
    darkSoft: Color(0xFF303846),
  );

  Accent({
    required this.light,
    required this.lightSoft,
    required this.dark,
    required this.darkInk,
    required this.darkSoft,
  });

  final Color light;
  final Color lightSoft;
  final Color dark;

  /// Text and icons on [dark]; on [light] they are white.
  final Color darkInk;
  final Color darkSoft;

  /// [colors] with this accent.
  SchplittColors apply(SchplittColors colors, Brightness brightness) =>
      brightness == Brightness.light
      ? colors.copyWith(
          accent: light,
          accentInk: const Color(0xFFFFFFFF),
          accentSoft: lightSoft,
        )
      : colors.copyWith(accent: dark, accentInk: darkInk, accentSoft: darkSoft);
}
