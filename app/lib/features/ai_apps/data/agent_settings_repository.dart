import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:schplitt/core/api/api_client.dart';
import 'package:schplitt/core/api/api_failure.dart';
import 'package:schplitt/core/sync/sync_store.dart';
import 'package:schplitt_api/schplitt_api.dart';

/// What the user lets AI agents do (ADR 0012): their own level, the AI
/// apps that signed in for them and their agent keys. Read from the
/// server when shown, like the activity log; `null` from servers before
/// it (0.1.0-rc.11).
final FutureProvider<AgentSettingsResponse?> agentSettingsProvider =
    FutureProvider.autoDispose((ref) async {
      try {
        final response = await ref
            .watch(apiProvider)
            .getAiApi()
            .getAgentSettings();
        final settings = response.requireData;
        // The app actions keep to it offline too.
        await ref.read(syncStoreProvider).replaceAgentAccess(settings.access);
        return settings;
      } on DioException catch (error) {
        if (apiFailureOf(error) == ApiFailure.notFound) return null;
        rethrow;
      }
    });

final agentSettingsEditorProvider = Provider<AgentSettingsEditor>(
  AgentSettingsEditor.new,
);

/// Changes the user's AI settings on the server; each change reloads
/// [agentSettingsProvider].
class AgentSettingsEditor {
  AgentSettingsEditor(this._ref);

  final Ref _ref;

  AiApi get _api => _ref.read(apiProvider).getAiApi();

  Future<void> setAccess(AgentAccessDto access) async {
    await _api.updateAgentSettings(
      updateAgentSettingsRequest: UpdateAgentSettingsRequest(
        (request) => request.access = access,
      ),
    );
    await _ref.read(syncStoreProvider).replaceAgentAccess(access);
    _ref.invalidate(agentSettingsProvider);
  }

  /// Lets the app in, or refuses it; either can change later.
  Future<void> decide(AgentAppResponse app, {required bool approve}) async {
    if (approve) {
      await _api.approveAgentApp(appId: app.id);
    } else {
      await _api.rejectAgentApp(appId: app.id);
    }
    _ref.invalidate(agentSettingsProvider);
  }

  /// Disconnects the app; when it signs in again, the user is asked again.
  Future<void> remove(AgentAppResponse app) async {
    await _api.removeAgentApp(appId: app.id);
    _ref.invalidate(agentSettingsProvider);
  }

  /// A new key; its token is in the answer only this once.
  Future<CreatedAgentKeyResponse> createKey(String name, int days) async {
    final response = await _api.createAgentKey(
      createAgentKeyRequest: CreateAgentKeyRequest(
        (request) => request
          ..name = name.trim()
          ..days = days,
      ),
    );
    _ref.invalidate(agentSettingsProvider);
    return response.requireData;
  }

  Future<void> revokeKey(AgentKeyResponse key) async {
    await _api.revokeAgentKey(keyId: key.id);
    _ref.invalidate(agentSettingsProvider);
  }
}

/// Days a key lives unless the user picks another lifetime, and the most.
const defaultKeyDays = 90;
const maxKeyDays = 365;

/// Key names have 1 to 100 characters once trimmed, as the server checks.
bool isValidKeyName(String name) {
  final length = name.trim().runes.length;
  return length >= 1 && length <= 100;
}
