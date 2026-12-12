import 'package:schplitt_api/schplitt_api.dart';

/// How far AI agents may go (ADR 0012), from nothing to changing others'
/// entries. The user sets a level for all their agents, the group's
/// owners one for the group; the lower one counts, as on the server.
const List<AgentAccessDto> agentLevels = [
  AgentAccessDto.none,
  AgentAccessDto.read,
  AgentAccessDto.add,
  AgentAccessDto.editOwn,
  AgentAccessDto.editAll,
];

/// Where users and groups start, as on the server: agents read and
/// record, but change nothing until someone allows more.
const AgentAccessDto defaultAgentAccess = AgentAccessDto.add;

/// The level stored as [name], or [fallback] for none or an unknown one
/// (a newer server's).
AgentAccessDto agentAccessNamed(String? name, AgentAccessDto fallback) {
  for (final level in agentLevels) {
    if (level.name == name) return level;
  }
  return fallback;
}

/// The level that counts in a group.
AgentAccessDto agentAccessWithin(AgentAccessDto user, AgentAccessDto group) =>
    agentLevels.indexOf(user) <= agentLevels.indexOf(group) ? user : group;

bool agentMayRead(AgentAccessDto level) =>
    agentLevels.indexOf(level) >= agentLevels.indexOf(AgentAccessDto.read);

bool agentMayAdd(AgentAccessDto level) =>
    agentLevels.indexOf(level) >= agentLevels.indexOf(AgentAccessDto.add);
