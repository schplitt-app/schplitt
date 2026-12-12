import 'package:material_ui/material_ui.dart';
import 'package:schplitt/features/ai_apps/domain/agent_access.dart';
import 'package:schplitt/features/ai_apps/presentation/agent_access_label.dart';
import 'package:schplitt/l10n/app_localizations.dart';
import 'package:schplitt_api/schplitt_api.dart';

/// How far AI agents may go (ADR 0012), as a slider from nothing to
/// changing others' entries, with the chosen level spelled out above it.
/// [onChanged] `null` shows it read-only.
class AgentAccessSlider extends StatelessWidget {
  const AgentAccessSlider({
    required this.title,
    required this.hint,
    required this.value,
    required this.onChanged,
    this.onChangeEnd,
    super.key,
  });

  final String title;
  final String hint;
  final AgentAccessDto value;
  final ValueChanged<AgentAccessDto>? onChanged;

  /// Once the user lets go, not while dragging.
  final ValueChanged<AgentAccessDto>? onChangeEnd;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final onChanged = this.onChanged;
    final onChangeEnd = this.onChangeEnd;
    final label = agentAccessLabel(l10n, value);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: theme.textTheme.titleMedium),
        const SizedBox(height: 4),
        Text(
          label,
          style: theme.textTheme.bodyLarge?.copyWith(
            color: theme.colorScheme.primary,
            fontWeight: FontWeight.w600,
          ),
        ),
        Slider(
          value: agentLevels.indexOf(value).toDouble(),
          max: (agentLevels.length - 1).toDouble(),
          divisions: agentLevels.length - 1,
          label: label,
          semanticFormatterCallback: (index) =>
              agentAccessLabel(l10n, agentLevels[index.round()]),
          onChanged: onChanged == null
              ? null
              : (index) => onChanged(agentLevels[index.round()]),
          onChangeEnd: onChangeEnd == null
              ? null
              : (index) => onChangeEnd(agentLevels[index.round()]),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  l10n.aiAccessNone,
                  style: theme.textTheme.bodySmall,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Text(
                  l10n.aiAccessEditAll,
                  style: theme.textTheme.bodySmall,
                  textAlign: TextAlign.end,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Text(
          hint,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}
