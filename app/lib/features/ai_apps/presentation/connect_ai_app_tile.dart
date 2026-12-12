import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:schplitt/features/ai_apps/data/agent_endpoint.dart';
import 'package:schplitt/features/ai_apps/presentation/ai_apps_page.dart';
import 'package:schplitt/l10n/app_localizations.dart';

/// "AI apps" (ADR 0012): opens the page where the user connects AI apps,
/// allows them and sets how far they may go. Shown only when the server
/// offers the MCP endpoint.
class ConnectAiAppTile extends ConsumerWidget {
  const ConnectAiAppTile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final endpoint = ref.watch(agentEndpointProvider).value;
    if (endpoint == null) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context);
    return ListTile(
      leading: const Icon(Icons.smart_toy_outlined),
      title: Text(l10n.aiAppsTitle),
      subtitle: Text(l10n.aiAppsHint),
      trailing: const Icon(Icons.chevron_right),
      onTap: () => Navigator.of(context)
          .push(MaterialPageRoute<void>(builder: (_) => const AiAppsPage())),
    );
  }
}
