import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:schplitt/features/ai_apps/data/agent_endpoint.dart';
import 'package:schplitt/l10n/app_localizations.dart';

/// "Connect an AI app" (ADR 0012): copies the server's MCP address, which
/// the user adds as a connector in Claude, Gemini or Le Chat. Shown only
/// when the server offers it.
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
      trailing: IconButton(
        icon: const Icon(Icons.copy),
        tooltip: l10n.aiAppsCopy,
        onPressed: () => _copy(context, endpoint),
      ),
      onTap: () => _copy(context, endpoint),
    );
  }

  Future<void> _copy(BuildContext context, Uri endpoint) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    await Clipboard.setData(ClipboardData(text: endpoint.toString()));
    messenger.showSnackBar(
      SnackBar(content: Text(l10n.aiAppsCopied(endpoint.toString()))),
    );
  }
}
