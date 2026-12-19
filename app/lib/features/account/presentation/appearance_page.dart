import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:schplitt/core/settings/device_settings.dart';
import 'package:schplitt/core/theme/accent_palette.dart';
import 'package:schplitt/core/widgets/settings_cards.dart';
import 'package:schplitt/l10n/app_localizations.dart';

/// Light or dark, the primary colour and the language of this device
/// (ADR 0004).
class AppearancePage extends ConsumerWidget {
  const AppearancePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final settings = ref.watch(deviceSettingsProvider);
    final controller = ref.read(deviceSettingsProvider.notifier);

    Widget heading(String text) => Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Text(text, style: theme.textTheme.titleSmall),
    );

    return SettingsTopicPage(
      title: l10n.appearance,
      hint: l10n.deviceHint,
      children: [
        heading(l10n.themeTitle),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: SegmentedButton<ThemeMode>(
            segments: [
              ButtonSegment(
                value: ThemeMode.system,
                label: Text(l10n.themeSystem),
              ),
              ButtonSegment(
                value: ThemeMode.light,
                label: Text(l10n.themeLight),
              ),
              ButtonSegment(value: ThemeMode.dark, label: Text(l10n.themeDark)),
            ],
            selected: {settings.themeMode},
            showSelectedIcon: false,
            onSelectionChanged: (selection) =>
                controller.setThemeMode(selection.single),
          ),
        ),
        heading(l10n.accentTitle),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Wrap(
            children: [
              for (final accent in Accent.values)
                _Swatch(
                  accent: accent,
                  label: accentLabel(l10n, accent),
                  selected: accent == settings.accent,
                  onTap: () => controller.setAccent(accent),
                ),
            ],
          ),
        ),
        heading(l10n.language),
        RadioGroup<String?>(
          groupValue: settings.language,
          onChanged: controller.setLanguage,
          child: Column(
            children: [
              for (final (code, label) in [
                (null, l10n.languageAuto),
                ('de', l10n.languageGerman),
                ('en', l10n.languageEnglish),
              ])
                RadioListTile<String?>(value: code, title: Text(label)),
            ],
          ),
        ),
      ],
    );
  }
}

/// The name of [mode] in the app's language.
String themeLabel(AppLocalizations l10n, ThemeMode mode) => switch (mode) {
  ThemeMode.system => l10n.themeSystem,
  ThemeMode.light => l10n.themeLight,
  ThemeMode.dark => l10n.themeDark,
};

/// The name of the language [code] in that language; `null` follows the
/// device.
String languageLabel(AppLocalizations l10n, String? code) => switch (code) {
  'de' => l10n.languageGerman,
  'en' => l10n.languageEnglish,
  _ => l10n.languageAuto,
};

/// The name of [accent] in the app's language.
String accentLabel(AppLocalizations l10n, Accent accent) => switch (accent) {
  Accent.jade => l10n.accentJade,
  Accent.ocean => l10n.accentOcean,
  Accent.indigo => l10n.accentIndigo,
  Accent.plum => l10n.accentPlum,
  Accent.rust => l10n.accentRust,
  Accent.ochre => l10n.accentOchre,
  Accent.slate => l10n.accentSlate,
};

/// A colour to choose: a circle in the colour as the current mode shows
/// it, ringed when chosen, with its name below.
class _Swatch extends StatelessWidget {
  const _Swatch({
    required this.accent,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final Accent accent;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = theme.brightness == Brightness.light
        ? accent.light
        : accent.dark;
    return Semantics(
      inMutuallyExclusiveGroup: true,
      checked: selected,
      button: true,
      label: label,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: SizedBox(
          width: 76,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Column(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: selected
                          ? theme.colorScheme.onSurface
                          : Colors.transparent,
                      width: 2,
                    ),
                  ),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: color,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Text(label, style: theme.textTheme.bodySmall),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
