import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:schplitt/core/api/api_failure.dart';
import 'package:schplitt/core/layout/adaptive_shell.dart';
import 'package:schplitt/core/widgets/error_view.dart';
import 'package:schplitt/features/ai_apps/data/agent_endpoint.dart';
import 'package:schplitt/features/ai_apps/data/agent_settings_repository.dart';
import 'package:schplitt/features/ai_apps/presentation/agent_access_slider.dart';
import 'package:schplitt/l10n/app_localizations.dart';
import 'package:schplitt_api/schplitt_api.dart';

/// "AI apps" (ADR 0012): the address to add in an AI app, the user's own
/// level, the apps that signed in, which reach nothing until the user
/// allows them unless the server trusts their host, and keys for apps
/// without a sign-in. Needs the server.
class AiAppsPage extends ConsumerStatefulWidget {
  const AiAppsPage({super.key});

  @override
  ConsumerState<AiAppsPage> createState() => _AiAppsPageState();
}

class _AiAppsPageState extends ConsumerState<AiAppsPage> {
  /// The level while the user drags the slider; `null` shows the stored.
  AgentAccessDto? _dragging;
  bool _busy = false;

  /// An app shows up once it called Schplitt after signing in, often while
  /// this page waits in the background: look again every few seconds while
  /// the app is in front, and when it comes back.
  static const _refreshEvery = Duration(seconds: 10);
  late final Timer _refreshTimer;
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _refreshTimer = Timer.periodic(_refreshEvery, (_) => _refresh());
    _lifecycle = AppLifecycleListener(onResume: _refresh);
  }

  @override
  void dispose() {
    _refreshTimer.cancel();
    _lifecycle.dispose();
    super.dispose();
  }

  /// Reloads the settings unless the user is changing them.
  void _refresh() {
    final inFront =
        WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed &&
        mounted &&
        (ModalRoute.of(context)?.isCurrent ?? true);
    if (!inFront || _busy || _dragging != null) return;
    ref.invalidate(agentSettingsProvider);
  }

  AgentSettingsEditor get _editor => ref.read(agentSettingsEditorProvider);

  /// Runs one change at a time and tells what went wrong.
  Future<void> _run(Future<void> Function() change) async {
    if (_busy) return;
    final messenger = ScaffoldMessenger.of(context);
    final l10n = AppLocalizations.of(context);
    setState(() => _busy = true);
    try {
      await change();
    } on Exception catch (error) {
      messenger.showSnackBar(
        SnackBar(content: Text(apiFailureMessage(l10n, error))),
      );
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
          _dragging = null;
        });
      }
    }
  }

  /// Pulled down: reloads and tells when that failed, as the page keeps
  /// what it showed.
  Future<void> _pullToRefresh() async {
    final messenger = ScaffoldMessenger.of(context);
    final l10n = AppLocalizations.of(context);
    try {
      ref.invalidate(agentSettingsProvider);
      await ref.read(agentSettingsProvider.future);
    } on Exception catch (error) {
      messenger.showSnackBar(
        SnackBar(content: Text(apiFailureMessage(l10n, error))),
      );
    }
  }

  Future<void> _copy(String text, String message) async {
    final messenger = ScaffoldMessenger.of(context);
    await Clipboard.setData(ClipboardData(text: text));
    messenger.showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _createKey() async {
    final input = await showDialog<({String name, int days})>(
      context: context,
      builder: (_) => const _NewKeyDialog(),
    );
    if (input == null || !mounted) return;
    CreatedAgentKeyResponse? created;
    await _run(() async {
      created = await _editor.createKey(input.name, input.days);
    });
    final key = created;
    if (key == null || !mounted) return;
    await showDialog<void>(
      context: context,
      builder: (context) => _CreatedKeyDialog(
        created: key,
        onCopy: () =>
            _copy(key.token, AppLocalizations.of(context).aiKeyCopied),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final settings = ref.watch(agentSettingsProvider);
    final endpoint = ref.watch(agentEndpointProvider).value;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.aiAppsTitle)),
      body: switch (settings) {
        // A later look that fails keeps what the page shows.
        AsyncValue(:final error?, hasValue: false) when !settings.isLoading =>
          ErrorView(
            error: error,
            onRetry: () => ref.invalidate(agentSettingsProvider),
          ),
        AsyncValue(hasValue: true, value: null) => Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Text(l10n.aiAppsNotOffered, textAlign: TextAlign.center),
          ),
        ),
        AsyncValue(:final value?) => SafeArea(
          top: false,
          child: ReadableWidth(child: _content(l10n, value, endpoint)),
        ),
        _ => const Center(child: CircularProgressIndicator()),
      },
    );
  }

  Widget _content(
    AppLocalizations l10n,
    AgentSettingsResponse settings,
    Uri? endpoint,
  ) {
    final theme = Theme.of(context);
    final pending = [
      for (final app in settings.apps)
        if (app.status == AgentAppStatusDto.pending) app,
    ];
    final decided = [
      for (final app in settings.apps)
        if (app.status != AgentAppStatusDto.pending) app,
    ];
    // Approved apps and working keys count against the server's limit.
    final used =
        settings.apps
            .where((app) => app.status == AgentAppStatusDto.approved)
            .length +
        settings.keys.length;
    final dates = DateFormat.yMMMd(Localizations.localeOf(context).toString());
    Widget heading(String text) => Padding(
      padding: const EdgeInsets.only(top: 24, bottom: 8),
      child: Text(text, style: theme.textTheme.titleMedium),
    );
    Widget hint(String text) => Text(
      text,
      style: theme.textTheme.bodySmall?.copyWith(
        color: theme.colorScheme.onSurfaceVariant,
      ),
    );

    return RefreshIndicator(
      onRefresh: _pullToRefresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          Text(l10n.aiAppsIntro),
          if (endpoint != null) ...[
            const SizedBox(height: 16),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(l10n.aiAppsAddress),
              subtitle: SelectableText(endpoint.toString()),
              trailing: IconButton(
                icon: const Icon(Icons.copy),
                tooltip: l10n.aiAppsCopy,
                onPressed: () =>
                    _copy(endpoint.toString(), l10n.aiAppsCopiedShort),
              ),
            ),
            Text(l10n.aiAppsSteps),
            const SizedBox(height: 8),
            hint(l10n.aiAppsPrivacy),
          ],
          const SizedBox(height: 24),
          AgentAccessSlider(
            title: l10n.aiAccessTitle,
            hint: l10n.aiAccessHint,
            value: _dragging ?? settings.access,
            onChanged: _busy
                ? null
                : (level) => setState(() => _dragging = level),
            onChangeEnd: (level) {
              if (level != settings.access) {
                unawaited(_run(() => _editor.setAccess(level)));
              } else {
                setState(() => _dragging = null);
              }
            },
          ),
          const SizedBox(height: 16),
          hint(l10n.aiClientsLimit(used, settings.maxClients)),
          if (pending.isNotEmpty) ...[
            heading(l10n.aiAppsPending),
            hint(l10n.aiAppsPendingHint),
            for (final app in pending)
              Card(
                margin: const EdgeInsets.only(top: 12),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(app.name, style: theme.textTheme.titleSmall),
                      Text(
                        app.origin == null
                            ? l10n.aiAppOriginUnknown
                            : l10n.aiAppOrigin(app.origin!),
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          FilledButton(
                            onPressed: _busy
                                ? null
                                : () => _run(
                                    () => _editor.decide(app, approve: true),
                                  ),
                            child: Text(l10n.aiAppApprove),
                          ),
                          OutlinedButton(
                            onPressed: _busy
                                ? null
                                : () => _run(
                                    () => _editor.decide(app, approve: false),
                                  ),
                            child: Text(l10n.aiAppReject),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
          ],
          if (decided.isNotEmpty) ...[
            heading(l10n.aiAppsConnected),
            for (final app in decided)
              Padding(
                padding: const EdgeInsets.only(top: 8, bottom: 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(_appName(app), style: theme.textTheme.bodyLarge),
                    Text(
                      app.status == AgentAppStatusDto.approved
                          ? l10n.aiAppApproved
                          : l10n.aiAppRejected,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        if (app.status == AgentAppStatusDto.rejected)
                          OutlinedButton(
                            onPressed: _busy
                                ? null
                                : () => _run(
                                    () => _editor.decide(app, approve: true),
                                  ),
                            child: Text(l10n.aiAppApprove),
                          ),
                        OutlinedButton(
                          onPressed: _busy
                              ? null
                              : () => _run(() => _editor.remove(app)),
                          child: Text(l10n.aiAppRemove),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
          ],
          heading(l10n.aiKeysTitle),
          hint(l10n.aiKeysHint),
          for (final key in settings.keys)
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(key.name),
              subtitle: Text(
                l10n.aiKeyExpires(dates.format(key.expiresAt.toLocal())),
              ),
              trailing: TextButton(
                onPressed: _busy
                    ? null
                    : () => _run(() => _editor.revokeKey(key)),
                child: Text(l10n.aiKeyRevoke),
              ),
            ),
          const SizedBox(height: 8),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: OutlinedButton.icon(
              onPressed: _busy ? null : _createKey,
              icon: const Icon(Icons.key_outlined),
              label: Text(l10n.aiKeyCreate),
            ),
          ),
        ],
      ),
    );
  }

  static String _appName(AgentAppResponse app) =>
      app.origin != null && app.origin != app.name
      ? '${app.name} (${app.origin})'
      : app.name;
}

/// Asks for a key's name and lifetime.
class _NewKeyDialog extends StatefulWidget {
  const _NewKeyDialog();

  @override
  State<_NewKeyDialog> createState() => _NewKeyDialogState();
}

class _NewKeyDialogState extends State<_NewKeyDialog> {
  final _name = TextEditingController();
  final _days = TextEditingController(text: '$defaultKeyDays');
  bool _touched = false;

  @override
  void dispose() {
    _name.dispose();
    _days.dispose();
    super.dispose();
  }

  int? get _validDays {
    final days = int.tryParse(_days.text.trim());
    return days != null && days >= 1 && days <= maxKeyDays ? days : null;
  }

  void _submit() {
    setState(() => _touched = true);
    final days = _validDays;
    if (!isValidKeyName(_name.text) || days == null) return;
    Navigator.of(context).pop((name: _name.text, days: days));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(l10n.aiKeyCreate),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _name,
            autofocus: true,
            maxLength: 100,
            decoration: InputDecoration(
              labelText: l10n.aiKeyName,
              errorText: _touched && !isValidKeyName(_name.text)
                  ? l10n.aiKeyNameInvalid
                  : null,
            ),
            onChanged: (_) => setState(() {}),
          ),
          TextField(
            controller: _days,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: InputDecoration(
              labelText: l10n.aiKeyDays,
              errorText: _validDays == null
                  ? l10n.aiKeyDaysInvalid(maxKeyDays)
                  : null,
            ),
            onChanged: (_) => setState(() {}),
            onSubmitted: (_) => _submit(),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
        ),
        FilledButton(onPressed: _submit, child: Text(l10n.aiKeyCreate)),
      ],
    );
  }
}

/// Shows a new key once, to copy.
class _CreatedKeyDialog extends StatelessWidget {
  const _CreatedKeyDialog({required this.created, required this.onCopy});

  final CreatedAgentKeyResponse created;
  final VoidCallback onCopy;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(l10n.aiKeyCreated(created.key.name)),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SelectableText(
            created.token,
            style: const TextStyle(fontFamily: 'monospace'),
          ),
          const SizedBox(height: 12),
          Text(l10n.aiKeyOnce),
        ],
      ),
      actions: [
        TextButton(onPressed: onCopy, child: Text(l10n.aiKeyCopy)),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(MaterialLocalizations.of(context).okButtonLabel),
        ),
      ],
    );
  }
}
