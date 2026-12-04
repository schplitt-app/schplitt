import 'package:material_ui/material_ui.dart';
import 'package:schplitt/core/theme/accent_palette.dart';
import 'package:schplitt/core/theme/schplitt_colors.dart';

/// The bundled variable font (`assets/fonts`), as on the web.
const fontFamily = 'Bricolage Grotesque';

/// Material 3 themes built from [SchplittColors] with the chosen [accent];
/// widgets use the colour scheme or the extension, never raw colours.
ThemeData schplittTheme(Brightness brightness, {Accent accent = Accent.jade}) {
  final colors = accent.apply(
    brightness == Brightness.light ? SchplittColors.light : SchplittColors.dark,
    brightness,
  );
  final scheme = ColorScheme(
    brightness: brightness,
    primary: colors.accent,
    onPrimary: colors.accentInk,
    primaryContainer: colors.accentSoft,
    onPrimaryContainer: colors.ink,
    secondary: colors.accent,
    onSecondary: colors.accentInk,
    secondaryContainer: colors.accentSoft,
    onSecondaryContainer: colors.ink,
    tertiary: colors.owes,
    onTertiary: colors.paper,
    error: colors.danger,
    onError: colors.paper,
    surface: colors.paper,
    onSurface: colors.ink,
    onSurfaceVariant: colors.muted,
    surfaceContainerLowest: colors.surface,
    surfaceContainerLow: colors.surface,
    surfaceContainer: colors.surface,
    surfaceContainerHigh: colors.sunken,
    surfaceContainerHighest: colors.sunken,
    outline: colors.muted,
    outlineVariant: colors.line,
  );

  final base = ThemeData(
    colorScheme: scheme,
    fontFamily: fontFamily,
    scaffoldBackgroundColor: colors.paper,
    extensions: [colors],
  );
  const stadium = StadiumBorder();
  // From the text theme, which carries the font: a style of its own would
  // replace it, and buttons would fall back to the platform's font.
  final buttonText = _weighted(
    base.textTheme.labelLarge!.copyWith(fontWeight: FontWeight.w600),
  );
  const buttonSize = Size(64, 44);
  final fieldBorder = OutlineInputBorder(
    borderRadius: BorderRadius.circular(8),
    borderSide: BorderSide(color: colors.line),
  );

  // Icons take the primary colour; on filled controls they keep the colour
  // of their text, and navigation keeps Material's selected and unselected
  // colours.
  final icons = IconThemeData(color: colors.accent);

  return base.copyWith(
    textTheme: _withWeightAxis(base.textTheme),
    iconTheme: icons,
    listTileTheme: ListTileThemeData(iconColor: colors.accent),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(foregroundColor: colors.accent),
    ),
    chipTheme: ChipThemeData(iconTheme: icons),
    appBarTheme: AppBarTheme(
      iconTheme: icons,
      actionsIconTheme: icons,
      backgroundColor: colors.paper,
      surfaceTintColor: Colors.transparent,
      scrolledUnderElevation: 0,
      titleTextStyle: _withWeightAxis(base.textTheme).titleLarge
          ?.copyWith(color: colors.ink, fontWeight: FontWeight.w700),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        shape: stadium,
        minimumSize: buttonSize,
        textStyle: buttonText,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        shape: stadium,
        minimumSize: buttonSize,
        foregroundColor: colors.ink,
        iconColor: colors.accent,
        textStyle: buttonText,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        shape: stadium,
        minimumSize: buttonSize,
        foregroundColor: colors.ink,
        iconColor: colors.accent,
        side: BorderSide(color: colors.line),
        textStyle: buttonText,
      ),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: colors.accent,
      foregroundColor: colors.accentInk,
      shape: stadium,
      elevation: 1,
    ),
    inputDecorationTheme: InputDecorationTheme(
      prefixIconColor: colors.accent,
      suffixIconColor: colors.accent,
      filled: true,
      fillColor: colors.surface,
      border: fieldBorder,
      enabledBorder: fieldBorder,
      focusedBorder: fieldBorder.copyWith(
        borderSide: BorderSide(color: colors.accent, width: 2),
      ),
      errorBorder: fieldBorder.copyWith(
        borderSide: BorderSide(color: colors.danger),
      ),
    ),
    cardTheme: CardThemeData(
      color: colors.surface,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: colors.line),
      ),
    ),
    dividerTheme: DividerThemeData(color: colors.line, space: 1),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: colors.surface,
      indicatorColor: colors.accentSoft,
      surfaceTintColor: Colors.transparent,
    ),
    navigationRailTheme: NavigationRailThemeData(
      backgroundColor: colors.surface,
      indicatorColor: colors.accentSoft,
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: colors.surface,
      surfaceTintColor: Colors.transparent,
      showDragHandle: true,
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: colors.surface,
      surfaceTintColor: Colors.transparent,
    ),
    snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
  );
}

/// A variable font only gets heavier through its `wght` axis; `fontWeight`
/// alone picks the regular instance on some platforms.
TextStyle _weighted(TextStyle style) {
  final weight = style.fontWeight;
  if (weight == null) return style;
  return style.copyWith(
    fontVariations: [FontVariation.weight(weight.value.toDouble())],
  );
}

TextTheme _withWeightAxis(TextTheme theme) => theme.copyWith(
  displayLarge: _optional(theme.displayLarge),
  displayMedium: _optional(theme.displayMedium),
  displaySmall: _optional(theme.displaySmall),
  headlineLarge: _optional(theme.headlineLarge),
  headlineMedium: _optional(theme.headlineMedium),
  headlineSmall: _optional(theme.headlineSmall),
  titleLarge: _optional(theme.titleLarge),
  titleMedium: _optional(theme.titleMedium),
  titleSmall: _optional(theme.titleSmall),
  bodyLarge: _optional(theme.bodyLarge),
  bodyMedium: _optional(theme.bodyMedium),
  bodySmall: _optional(theme.bodySmall),
  labelLarge: _optional(theme.labelLarge),
  labelMedium: _optional(theme.labelMedium),
  labelSmall: _optional(theme.labelSmall),
);

TextStyle? _optional(TextStyle? style) =>
    style == null ? null : _weighted(style);

/// [style] in [weight], with the font's `wght` axis set to match.
TextStyle weighted(TextStyle style, FontWeight weight) =>
    _weighted(style.copyWith(fontWeight: weight));
