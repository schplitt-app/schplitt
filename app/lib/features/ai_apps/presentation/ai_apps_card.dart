import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:schplitt/core/widgets/settings_cards.dart';
import 'package:schplitt/features/ai_apps/data/agent_endpoint.dart';
import 'package:schplitt/features/ai_apps/data/agent_settings_repository.dart';
import 'package:schplitt/features/ai_apps/presentation/agent_access_label.dart';
import 'package:schplitt/features/ai_apps/presentation/ai_apps_page.dart';
import 'package:schplitt/l10n/app_localizations.dart';
import 'package:schplitt_api/schplitt_api.dart';

/// "AI apps" (ADR 0012): opens the page where the user connects AI apps,
/// allows them and sets how far they may go. Shown only when the server
/// offers the MCP endpoint.
class AiAppsCard extends ConsumerWidget {
  const AiAppsCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final endpoint = ref.watch(agentEndpointProvider).value;
    if (endpoint == null) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context);
    final settings = ref.watch(agentSettingsProvider).value;
    final pending =
        settings?.apps
            .where((app) => app.status == AgentAppStatusDto.pending)
            .length ??
        0;
    return SettingsCard(
      icon: Icons.smart_toy_outlined,
      title: l10n.aiAppsTitle,
      summary: settings == null
          ? l10n.aiAppsHint
          : pending > 0
          ? l10n.aiAppsSummaryPending(pending)
          : agentAccessLabel(l10n, settings.access),
      onTap: () => openSettingsPage<void>(context, const AiAppsPage()),
    );
  }
}
