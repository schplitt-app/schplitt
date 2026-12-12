import 'package:schplitt/l10n/app_localizations.dart';
import 'package:schplitt_api/schplitt_api.dart';

/// A level for AI agents (ADR 0012) in the user's words.
String agentAccessLabel(AppLocalizations l10n, AgentAccessDto level) =>
    switch (level) {
      AgentAccessDto.none => l10n.aiAccessNone,
      AgentAccessDto.read => l10n.aiAccessRead,
      AgentAccessDto.add => l10n.aiAccessAdd,
      AgentAccessDto.editOwn => l10n.aiAccessEditOwn,
      _ => l10n.aiAccessEditAll,
    };
