import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:schplitt/core/router.dart';
import 'package:schplitt/features/invites/data/opened_invite.dart';
import 'package:schplitt/features/invites/domain/invite_link.dart';
import 'package:schplitt/l10n/app_localizations.dart';

/// Asks for an invite link, e.g. copied from a chat, and opens it.
Future<void> showPasteInvite(BuildContext context, WidgetRef ref) async {
  final link = await showDialog<InviteLink>(
    context: context,
    builder: (context) => const _PasteInviteDialog(),
  );
  if (link == null || !context.mounted) return;
  ref.read(openedInviteProvider.notifier).open(link);
  context.go(Routes.invite);
}

class _PasteInviteDialog extends StatefulWidget {
  const _PasteInviteDialog();

  @override
  State<_PasteInviteDialog> createState() => _PasteInviteDialogState();
}

class _PasteInviteDialogState extends State<_PasteInviteDialog> {
  final _text = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _submit() {
    final link = parseInviteLink(_text.text, allowHttp: kDebugMode);
    if (link == null) {
      setState(() => _error = AppLocalizations.of(context).invitePasteInvalid);
      return;
    }
    Navigator.of(context).pop(link);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(l10n.inviteJoinWithLink),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l10n.invitePasteHint),
          const SizedBox(height: 16),
          TextField(
            controller: _text,
            autofocus: true,
            autocorrect: false,
            enableSuggestions: false,
            keyboardType: TextInputType.url,
            textInputAction: TextInputAction.go,
            onSubmitted: (_) => _submit(),
            decoration: InputDecoration(
              labelText: l10n.inviteLink,
              errorText: _error,
              errorMaxLines: 3,
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.cancel),
        ),
        FilledButton(onPressed: _submit, child: Text(l10n.inviteOpen)),
      ],
    );
  }
}
