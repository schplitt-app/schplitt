import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:schplitt/core/api/api_failure.dart';
import 'package:schplitt/core/db/app_database.dart';
import 'package:schplitt/core/layout/adaptive_shell.dart';
import 'package:schplitt/features/invites/data/invites_repository.dart';
import 'package:schplitt/l10n/app_localizations.dart';
import 'package:share_plus/share_plus.dart';

/// Lifetimes to choose from, in hours; the server's default is a week.
const inviteLifetimes = [1, 24, 168, 720];
const defaultInviteLifetime = 168;

/// Limits to choose from; `null` lets the link be used any number of times.
const inviteUseLimits = <int?>[null, 1, 2, 5, 10, 20];

/// Creates an invite link and offers to share it. With a [placeholder] it
/// is a personal invite that hands that placeholder over and works once
/// (ADR 0004).
class CreateInviteForm extends ConsumerStatefulWidget {
  const CreateInviteForm({
    required this.group,
    this.placeholder,
    this.onCreated,
    super.key,
  });

  final GroupRow group;
  final MemberRow? placeholder;

  /// The invite exists; the form stays open to share it.
  final VoidCallback? onCreated;

  @override
  ConsumerState<CreateInviteForm> createState() => _CreateInviteFormState();
}

class _CreateInviteFormState extends ConsumerState<CreateInviteForm> {
  int _lifetime = defaultInviteLifetime;
  int? _maxUses;
  bool _saving = false;
  String? _error;
  CreatedInvite? _created;

  Future<void> _create() async {
    final l10n = AppLocalizations.of(context);
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final created = await ref
          .read(invitesRepositoryProvider)
          .create(
            widget.group.id,
            expiresInHours: _lifetime,
            maxUses: _maxUses,
            placeholderId: widget.placeholder?.id,
          );
      if (!mounted) return;
      setState(() => _created = created);
      widget.onCreated?.call();
    } on Exception catch (error) {
      if (!mounted) return;
      setState(() => _error = apiFailureMessage(l10n, error));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final placeholder = widget.placeholder;
    final created = _created;

    return Scaffold(
      appBar: AppBar(
        leading: const CloseButton(),
        title: Text(
          placeholder == null
              ? l10n.inviteTitle
              : l10n.invitePersonalTitle(placeholder.displayName),
        ),
      ),
      body: SafeArea(
        top: false,
        child: ReadableWidth(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
            children: [
              Text(
                placeholder == null
                    ? l10n.inviteDescription
                    : l10n.invitePersonalDescription(placeholder.displayName),
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 24),
              if (created == null)
                ..._options(l10n)
              else
                _Share(group: widget.group, created: created),
              if (_error case final error?) ...[
                const SizedBox(height: 16),
                Text(error, style: TextStyle(color: theme.colorScheme.error)),
              ],
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _options(AppLocalizations l10n) => [
    DropdownButtonFormField<int>(
      initialValue: _lifetime,
      decoration: InputDecoration(labelText: l10n.inviteLifetime),
      items: [
        for (final hours in inviteLifetimes)
          DropdownMenuItem(
            value: hours,
            child: Text(
              hours < 24
                  ? l10n.inviteHours(hours)
                  : l10n.inviteDays(hours ~/ 24),
            ),
          ),
      ],
      onChanged: _saving
          ? null
          : (value) => setState(() => _lifetime = value ?? _lifetime),
    ),
    if (widget.placeholder == null) ...[
      const SizedBox(height: 16),
      DropdownButtonFormField<int?>(
        initialValue: _maxUses,
        decoration: InputDecoration(labelText: l10n.inviteMaxUses),
        items: [
          for (final limit in inviteUseLimits)
            DropdownMenuItem(
              value: limit,
              child: Text(
                limit == null
                    ? l10n.inviteUsesAny
                    : l10n.inviteUsesLimit(limit),
              ),
            ),
        ],
        onChanged: _saving ? null : (value) => setState(() => _maxUses = value),
      ),
    ],
    const SizedBox(height: 24),
    Align(
      alignment: AlignmentDirectional.centerEnd,
      child: FilledButton(
        onPressed: _saving ? null : _create,
        child: _saving
            ? const SizedBox.square(
                dimension: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : Text(l10n.inviteCreateSubmit),
      ),
    ),
  ];
}

/// The new link with ways to pass it on.
class _Share extends StatelessWidget {
  const _Share({required this.group, required this.created});

  final GroupRow group;
  final CreatedInvite created;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final link = created.link.shared.toString();
    final expires = DateFormat.yMMMd(locale)
        .add_jm()
        .format(created.invite.expiresAt.toLocal());

    Future<void> copy() async {
      final messenger = ScaffoldMessenger.of(context);
      await Clipboard.setData(ClipboardData(text: link));
      messenger.showSnackBar(SnackBar(content: Text(l10n.inviteCopied)));
    }

    Future<void> share() async {
      final box = context.findRenderObject() as RenderBox?;
      await SharePlus.instance.share(
        ShareParams(
          text: l10n.inviteShareText(group.name, link),
          subject: group.name,
          // Where the share sheet points on iPads.
          sharePositionOrigin: box == null
              ? null
              : box.localToGlobal(Offset.zero) & box.size,
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l10n.inviteLink, style: theme.textTheme.titleSmall),
        const SizedBox(height: 8),
        DecoratedBox(
          decoration: BoxDecoration(
            border: Border.all(color: theme.colorScheme.outlineVariant),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: SelectableText(
              link,
              style: const TextStyle(fontFamily: 'monospace', fontSize: 13),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          l10n.inviteLinkHint(expires),
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            FilledButton.icon(
              onPressed: share,
              icon: const Icon(Icons.share_outlined),
              label: Text(l10n.inviteShare),
            ),
            OutlinedButton.icon(
              onPressed: copy,
              icon: const Icon(Icons.copy_outlined),
              label: Text(l10n.inviteCopy),
            ),
          ],
        ),
        const SizedBox(height: 32),
        Center(
          // Dark modules on white, also in dark mode, so cameras read it.
          child: QrImageView(
            data: link,
            size: 220,
            backgroundColor: Colors.white,
            semanticsLabel: l10n.inviteQrLabel,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          l10n.inviteQrHint,
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}
