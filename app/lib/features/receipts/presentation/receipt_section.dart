import 'dart:async';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:open_filex/open_filex.dart';
import 'package:schplitt/core/db/app_database.dart';
import 'package:schplitt/core/format/sizes.dart';
import 'package:schplitt/core/settings/device_settings.dart';
import 'package:schplitt/core/sync/receipt_files.dart';
import 'package:schplitt/core/sync/sync_controller.dart';
import 'package:schplitt/core/theme/app_theme.dart';
import 'package:schplitt/core/theme/schplitt_colors.dart';
import 'package:schplitt/features/entries/presentation/form_parts.dart';
import 'package:schplitt/features/receipts/data/receipts_repository.dart';
import 'package:schplitt/features/receipts/domain/receipt_rules.dart';
import 'package:schplitt/l10n/app_localizations.dart';

/// Files picked for an expense that is not saved yet; the form queues them
/// once it has the expense's ID.
class ReceiptDraft extends ChangeNotifier {
  final List<PreparedReceipt> _picked = [];

  List<PreparedReceipt> get picked => List.unmodifiable(_picked);

  void _add(PreparedReceipt receipt) {
    _picked.add(receipt);
    notifyListeners();
  }

  void _remove(String id) {
    _picked.removeWhere((receipt) => receipt.id == id);
    notifyListeners();
  }
}

enum _Source { camera, gallery, file }

/// The receipts of an expense in its form (ADR 0006). For a
/// saved expense, adding and deleting take effect at once and sync like
/// everything else; for a new one, picked files wait in [draft] until the
/// expense is saved.
class ReceiptSection extends ConsumerStatefulWidget {
  const ReceiptSection({
    required this.group,
    required this.expenseId,
    required this.editable,
    required this.draft,
    this.enabled = true,
    super.key,
  });

  final GroupRow group;

  /// `null` for a new expense.
  final String? expenseId;

  /// Whether the user may add and delete receipts: as for changing the
  /// expense.
  final bool editable;
  final ReceiptDraft draft;

  /// `false` while the form saves: files picked then would be lost.
  final bool enabled;

  @override
  ConsumerState<ReceiptSection> createState() => _ReceiptSectionState();
}

class _ReceiptSectionState extends ConsumerState<ReceiptSection> {
  int _preparing = 0;
  String? _problem;

  @override
  void initState() {
    super.initState();
    widget.draft.addListener(_changed);
  }

  @override
  void dispose() {
    widget.draft.removeListener(_changed);
    super.dispose();
  }

  void _changed() => setState(() {});

  ReceiptsRepository get _repository => ref.read(receiptsRepositoryProvider);

  ReceiptLimits get _limits =>
      ref.read(receiptLimitsProvider).value ?? const ReceiptLimits();

  Future<void> _pick(List<ReceiptItem> items) async {
    final l10n = AppLocalizations.of(context);
    final perExpense = _limits.perExpense;
    final taken =
        items.where((i) => !(i is WaitingReceipt && i.refused)).length +
        widget.draft.picked.length +
        _preparing;
    final room = perExpense - taken;
    if (room <= 0) {
      setState(() => _problem = l10n.receiptsLimit(perExpense));
      return;
    }
    final source = await showModalBottomSheet<_Source>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final (source, icon, label) in [
              (_Source.camera, Icons.photo_camera_outlined, l10n.receiptCamera),
              (
                _Source.gallery,
                Icons.photo_library_outlined,
                l10n.receiptGallery,
              ),
              (_Source.file, Icons.description_outlined, l10n.receiptFile),
            ])
              ListTile(
                leading: Icon(icon),
                title: Text(label),
                onTap: () => Navigator.of(context).pop(source),
              ),
          ],
        ),
      ),
    );
    if (source == null) return;
    final List<XFile> files;
    final picker = ImagePicker();
    switch (source) {
      case _Source.camera:
        files = [
          ?await picker.pickImage(
            source: ImageSource.camera,
            requestFullMetadata: false,
          ),
        ];
      case _Source.gallery:
        files = room == 1
            ? [
                ?await picker.pickImage(
                  source: ImageSource.gallery,
                  requestFullMetadata: false,
                ),
              ]
            : await picker.pickMultiImage(
                limit: room,
                requestFullMetadata: false,
              );
      case _Source.file:
        files = [
          for (final file in await FilePicker.pickFiles(
            type: FileType.custom,
            allowedExtensions: const [
              'pdf',
              'jpg',
              'jpeg',
              'png',
              'heic',
              'heif',
            ],
          ))
            file.xFile,
        ];
    }
    if (!mounted || files.isEmpty) return;
    setState(() {
      _problem = files.length > room ? l10n.receiptsLimit(perExpense) : null;
      _preparing += files.take(room).length;
    });
    for (final file in files.take(room)) {
      await _prepare(file);
    }
  }

  /// One after another: decoding several large photos at once could take
  /// more memory than a phone gives the app.
  Future<void> _prepare(XFile file) async {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final maxBytes = _limits.maxBytes;
    try {
      final prepared = await _repository.prepare(file, maxBytes: maxBytes);
      if (!mounted) return;
      if (widget.expenseId case final expenseId?) {
        await _repository.add(widget.group, expenseId, [prepared]);
        unawaited(ref.read(syncControllerProvider.notifier).sync());
      } else {
        widget.draft._add(prepared);
      }
    } on ReceiptProblemException catch (error) {
      if (!mounted) return;
      setState(
        () => _problem = switch (error.problem) {
          ReceiptProblem.notAReceipt => l10n.receiptNotAReceipt,
          ReceiptProblem.tooLarge => l10n.receiptTooLarge(
            formatSize(maxBytes, locale),
          ),
        },
      );
    } on Exception {
      // E.g. a photo the picker could not hand over, or a full disk; the
      // other picked files still get their turn.
      if (!mounted) return;
      setState(() => _problem = l10n.receiptUnreadable);
    } finally {
      if (mounted) setState(() => _preparing--);
    }
  }

  /// Opens [item]: a waiting one from [local] if the tile has it, else
  /// from the cache or the server. A stored one's tile may show only its
  /// thumbnail, so that never counts.
  Future<void> _open(ReceiptItem item, File? local) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final File file;
    try {
      // A picked file is gone once uploaded; then the stored one counts.
      file = item is! StoredReceipt && local != null && local.existsSync()
          ? local
          : await _repository.file(widget.group, item);
    } on Exception {
      messenger.showSnackBar(SnackBar(content: Text(l10n.receiptOpenFailed)));
      return;
    }
    await _show(file, pdf: item.isPdf);
  }

  /// Shows a photo here and a PDF in the system's viewer.
  Future<void> _show(File file, {required bool pdf}) async {
    if (!mounted) return;
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    if (pdf) {
      final result = await OpenFilex.open(file.path, type: 'application/pdf');
      if (result.type != ResultType.done) {
        messenger.showSnackBar(SnackBar(content: Text(l10n.receiptNoViewer)));
      }
      return;
    }
    await Navigator.of(
      context,
      rootNavigator: true,
    ).push(MaterialPageRoute<void>(builder: (_) => ReceiptViewer(file: file)));
  }

  Future<void> _remove(ReceiptItem item) async {
    final l10n = AppLocalizations.of(context);
    switch (item) {
      case StoredReceipt(:final row):
        final confirmed = await confirmDelete(
          context,
          l10n.receiptDeleteConfirm,
          title: l10n.receiptDeleteTitle,
        );
        if (!confirmed || !mounted) return;
        await _repository.delete(widget.group, row);
        unawaited(ref.read(syncControllerProvider.notifier).sync());
      case WaitingReceipt():
        await _repository.discard(item.id);
    }
  }

  Future<void> _removeDraft(PreparedReceipt receipt) async {
    widget.draft._remove(receipt.id);
    await _repository.forget([receipt]);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final expenseId = widget.expenseId;
    final items = expenseId == null
        ? const <ReceiptItem>[]
        : ref.watch(receiptsProvider(expenseId)).value ?? const [];
    final picked = widget.draft.picked;
    final editable = widget.editable;
    final enabled = editable && widget.enabled;
    if (!editable && items.isEmpty) return const SizedBox.shrink();

    String name({required bool pdf}) =>
        pdf ? l10n.receiptPdf : l10n.receiptPhoto;
    String label(int size, {required bool pdf}) =>
        '${name(pdf: pdf)} · ${formatSize(size, locale)}';
    final muted = theme.textTheme.bodyMedium?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                l10n.receiptsTitle,
                style: theme.textTheme.titleSmall,
              ),
            ),
            if (editable)
              TextButton.icon(
                onPressed: !enabled || _preparing > 0
                    ? null
                    : () => _pick(items),
                icon: const Icon(Icons.attach_file),
                label: Text(l10n.receiptAdd),
              ),
          ],
        ),
        if (editable)
          Text(
            l10n.receiptsHint(
              formatSize(
                (ref.watch(receiptLimitsProvider).value ??
                        const ReceiptLimits())
                    .maxBytes,
                locale,
              ),
            ),
            style: muted,
          ),
        for (final item in items)
          _ReceiptTile(
            // Uploaded, a waiting receipt becomes a stored one with a file
            // of its own.
            key: ValueKey((item.runtimeType, item.id)),
            group: widget.group,
            item: item,
            label: label(item.size, pdf: item.isPdf),
            status: switch (item) {
              StoredReceipt() => null,
              WaitingReceipt(:final row) when item.refused => _refusal(
                l10n,
                row,
              ),
              WaitingReceipt() => l10n.receiptWaiting,
            },
            failed: item is WaitingReceipt && item.refused,
            onOpen: (local) => _open(item, local),
            onRemove: enabled ? () => _remove(item) : null,
            removeLabel: item is StoredReceipt
                ? l10n.receiptDelete(name(pdf: item.isPdf))
                : l10n.receiptRemove(name(pdf: item.isPdf)),
          ),
        for (final receipt in picked)
          _ReceiptTile(
            key: ValueKey(receipt.id),
            group: widget.group,
            item: null,
            draftId: receipt.id,
            pdf: receipt.isPdf,
            label: label(receipt.size, pdf: receipt.isPdf),
            status: l10n.receiptWithExpense,
            failed: false,
            onOpen: (local) async => await _show(
              local ?? await ref.read(receiptFilesProvider).upload(receipt.id),
              pdf: receipt.isPdf,
            ),
            onRemove: enabled ? () => _removeDraft(receipt) : null,
            removeLabel: l10n.receiptRemove(name(pdf: receipt.isPdf)),
          ),
        if (_preparing > 0)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(
              children: [
                const SizedBox.square(
                  dimension: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
                const SizedBox(width: 12),
                Text(l10n.receiptPreparing, style: muted),
              ],
            ),
          ),
        if (_problem case final problem?)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              problem,
              style: TextStyle(color: theme.colorScheme.error),
            ),
          ),
      ],
    );
  }

  static String _refusal(AppLocalizations l10n, ReceiptUploadRow row) =>
      switch (row.refusedCode) {
        'receipt_too_large' => l10n.receiptRefusedTooLarge,
        'too_many_receipts' => l10n.receiptRefusedTooMany,
        'not_a_receipt' => l10n.receiptNotAReceipt,
        'file_missing' => l10n.receiptFileMissing,
        _ => l10n.receiptRefused,
      };
}

/// One receipt: a thumbnail for photos, what it is, its state, and ways to
/// open and remove it.
class _ReceiptTile extends ConsumerStatefulWidget {
  const _ReceiptTile({
    required this.group,
    required this.item,
    required this.label,
    required this.status,
    required this.failed,
    required this.onOpen,
    required this.onRemove,
    required this.removeLabel,
    this.draftId,
    this.pdf,
    super.key,
  });

  final GroupRow group;

  /// `null` for a file picked for a new expense, named by [draftId].
  final ReceiptItem? item;
  final String? draftId;
  final bool? pdf;
  final String label;
  final String? status;
  final bool failed;

  /// Opens the receipt; gets the file if it is already on the device.
  final Future<void> Function(File? local) onOpen;
  final VoidCallback? onRemove;
  final String removeLabel;

  @override
  ConsumerState<_ReceiptTile> createState() => _ReceiptTileState();
}

class _ReceiptTileState extends ConsumerState<_ReceiptTile> {
  /// The file of a photo, for its thumbnail; `null` while it loads or if
  /// it cannot, e.g. offline.
  late final Future<File?> _photo = _loadPhoto();

  bool get _isPdf => widget.item?.isPdf ?? widget.pdf ?? false;

  Future<File?> _loadPhoto() async {
    if (_isPdf) return null;
    try {
      if (widget.draftId case final id?) {
        return await ref.read(receiptFilesProvider).upload(id);
      }
      return await ref
          .read(receiptsRepositoryProvider)
          .thumbnail(widget.group, widget.item!);
    } on Exception {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.extension<SchplittColors>()!;
    return FutureBuilder<File?>(
      future: _photo,
      builder: (context, snapshot) {
        final photo = snapshot.data;
        return ListTile(
          contentPadding: EdgeInsets.zero,
          minTileHeight: 72,
          onTap: () => widget.onOpen(photo),
          leading: ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: SizedBox.square(
              dimension: 56,
              child: photo != null
                  ? Image.file(
                      photo,
                      fit: BoxFit.cover,
                      cacheWidth: 168,
                      errorBuilder: (_, _, _) => _icon(colors),
                    )
                  : _icon(colors),
            ),
          ),
          title: Text(
            widget.label,
            semanticsLabel: l10n.receiptOpen(widget.label),
          ),
          subtitle: widget.status == null
              ? null
              : Text(
                  widget.status!,
                  style: widget.failed
                      ? TextStyle(color: theme.colorScheme.error)
                      : null,
                ),
          trailing: widget.onRemove == null
              ? null
              : IconButton(
                  tooltip: widget.removeLabel,
                  icon: const Icon(Icons.close),
                  onPressed: widget.onRemove,
                ),
        );
      },
    );
  }

  Widget _icon(SchplittColors colors) => ColoredBox(
    color: colors.sunken,
    child: Icon(
      _isPdf ? Icons.description_outlined : Icons.image_outlined,
      color: colors.accent,
    ),
  );
}

/// A photo receipt, as large as the screen, to zoom into.
class ReceiptViewer extends ConsumerWidget {
  const ReceiptViewer({required this.file, super.key});

  final File file;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final accent = ref.watch(deviceSettingsProvider.select((s) => s.accent));
    // Dark in either mode, so the photo stands out; the dark theme keeps
    // the bar's title and icons readable.
    return Theme(
      data: schplittTheme(Brightness.dark, accent: accent),
      child: Scaffold(
        backgroundColor: Colors.black,
        appBar: AppBar(
          backgroundColor: Colors.black,
          title: Text(l10n.receiptViewTitle),
        ),
        body: InteractiveViewer(
          maxScale: 6,
          child: Center(child: Image.file(file)),
        ),
      ),
    );
  }
}
