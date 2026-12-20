import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:schplitt/core/api/api_failure.dart';
import 'package:schplitt/core/auth/auth_controller.dart';
import 'package:schplitt/core/db/app_database.dart';
import 'package:schplitt/core/router.dart';
import 'package:schplitt/core/settings/server_url.dart';
import 'package:schplitt/features/groups/data/group_uploader.dart';
import 'package:schplitt/features/groups/data/groups_repository.dart';
import 'package:schplitt/features/groups/data/local_groups.dart';
import 'package:schplitt/l10n/app_localizations.dart';

/// Set once the user signed in; the groups page then offers to upload
/// the local groups (ADR 0007).
final uploadOfferProvider = NotifierProvider<UploadOffer, bool>(
  UploadOffer.new,
);

class UploadOffer extends Notifier<bool> {
  @override
  bool build() => false;

  void signedIn() => state = true;

  /// Whether the offer was due; it is not any more.
  bool take() {
    final due = state;
    state = false;
    return due;
  }
}

/// Uploads [groups] one after the other and tells the user how it went.
/// Returns whether all went up.
Future<bool> uploadGroups(
  BuildContext context,
  WidgetRef ref,
  List<GroupRow> groups,
) async {
  final l10n = AppLocalizations.of(context);
  final messenger = ScaffoldMessenger.of(context);
  final uploader = ref.read(groupUploaderProvider);
  final failed = <String>[];
  String? reason;
  for (final group in groups) {
    try {
      await uploader.upload(group.id);
    } on GroupIdTakenException {
      failed.add(group.name);
      reason ??= l10n.uploadIdTaken;
    } on Exception catch (error) {
      failed.add(group.name);
      reason ??= apiFailureMessage(l10n, error);
    }
  }
  messenger.showSnackBar(
    SnackBar(
      content: Text(
        failed.isEmpty
            ? l10n.uploadDone(groups.length)
            : l10n.uploadFailed(failed.join(', '), reason!),
      ),
    ),
  );
  return failed.isEmpty;
}

/// Offers to upload the local groups after signing in: all ticked,
/// unticked ones stay on the device.
Future<void> offerUpload(BuildContext context, WidgetRef ref) async {
  final groups = await ref.read(localGroupsProvider).all();
  if (groups.isEmpty || !context.mounted) return;
  final chosen = await showDialog<List<GroupRow>>(
    context: context,
    builder: (context) => _UploadDialog(groups: groups),
  );
  if (chosen == null || chosen.isEmpty || !context.mounted) return;
  await uploadGroups(context, ref, chosen);
}

class _UploadDialog extends StatefulWidget {
  const _UploadDialog({required this.groups});

  final List<GroupRow> groups;

  @override
  State<_UploadDialog> createState() => _UploadDialogState();
}

class _UploadDialogState extends State<_UploadDialog> {
  late final Set<String> _ticked = {
    for (final group in widget.groups) group.id,
  };

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(l10n.uploadTitle),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l10n.uploadDescription),
            const SizedBox(height: 8),
            for (final group in widget.groups)
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                value: _ticked.contains(group.id),
                title: Text(group.name),
                onChanged: (on) => setState(
                  () => on ?? false
                      ? _ticked.add(group.id)
                      : _ticked.remove(group.id),
                ),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.uploadLater),
        ),
        FilledButton(
          onPressed: _ticked.isEmpty
              ? null
              : () => Navigator.of(context).pop([
                  for (final group in widget.groups)
                    if (_ticked.contains(group.id)) group,
                ]),
          child: Text(l10n.uploadSubmit),
        ),
      ],
    );
  }
}

/// Says that [group] lives only on this device and offers its upload,
/// or the sign-in it needs.
class LocalGroupCard extends ConsumerStatefulWidget {
  const LocalGroupCard({
    required this.group,
    this.margin = const EdgeInsets.fromLTRB(16, 8, 16, 0),
    super.key,
  });

  final GroupRow group;
  final EdgeInsetsGeometry margin;

  @override
  ConsumerState<LocalGroupCard> createState() => _LocalGroupCardState();
}

class _LocalGroupCardState extends ConsumerState<LocalGroupCard> {
  bool _busy = false;

  Future<void> _upload() async {
    setState(() => _busy = true);
    await uploadGroups(context, ref, [widget.group]);
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final signedIn = ref.watch(
      authControllerProvider.select((session) => session != null),
    );
    final hasServer = ref.watch(serverUrlProvider) != null;
    // Gone once uploaded.
    final local = ref.watch(groupProvider(widget.group.id)).value?.local;
    if (local == false) return const SizedBox.shrink();
    return Card(
      margin: widget.margin,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 8, 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.smartphone_outlined,
                  size: 20,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    l10n.localGroupTitle,
                    style: theme.textTheme.titleSmall,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              signedIn ? l10n.localGroupUploadHint : l10n.localGroupSignInHint,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: signedIn
                  ? TextButton.icon(
                      onPressed: _busy ? null : _upload,
                      icon: const Icon(Icons.cloud_upload_outlined),
                      label: Text(l10n.uploadSubmit),
                    )
                  : TextButton(
                      onPressed: () => context.go(
                        Routes.connect(
                          hasServer: hasServer,
                          from: GoRouter.of(context).state.uri,
                        ),
                      ),
                      child: Text(l10n.signIn),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
