import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:schplitt/core/format/dates.dart';
import 'package:schplitt/features/balances/domain/balances.dart';
import 'package:schplitt/features/entries/data/entries_repository.dart';
import 'package:schplitt/features/export/data/report_pdf.dart';
import 'package:schplitt/features/export/domain/group_export.dart';
import 'package:schplitt/features/groups/data/groups_repository.dart';
import 'package:schplitt/l10n/app_localizations.dart';
import 'package:share_plus/share_plus.dart';

/// Exports the group's entries as CSV or as a PDF report and passes the
/// file on through the share sheet (ADR 0006). Works offline: everything
/// comes from the store.
class GroupExportSection extends ConsumerStatefulWidget {
  const GroupExportSection({required this.groupId, super.key});

  final String groupId;

  @override
  ConsumerState<GroupExportSection> createState() => _GroupExportSectionState();
}

class _GroupExportSectionState extends ConsumerState<GroupExportSection> {
  bool _busy = false;

  Future<ExportSource?> _source() async {
    final id = widget.groupId;
    final group = await ref.read(groupProvider(id).future);
    if (group == null) return null;
    return ExportSource(
      group: group,
      members: await ref.read(membersProvider(id).future),
      categories: await ref.read(categoriesProvider(id).future),
      minorUnits: await ref.read(minorUnitsProvider.future),
      entries: await ref.read(entriesProvider(id).future),
    );
  }

  /// Builds the file with [build] and offers it to share; says so if that
  /// fails.
  Future<void> _export(
    String extension,
    String mimeType,
    Future<Uint8List> Function(ExportSource source) build,
  ) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final box = context.findRenderObject() as RenderBox?;
    setState(() => _busy = true);
    try {
      final source = await _source();
      if (source == null) throw StateError('The group is not stored.');
      final bytes = await build(source);
      // A folder per export, so the file keeps its name and an earlier
      // one being shared is not overwritten.
      final folder = await (await getTemporaryDirectory()).createTemp(
        'export-',
      );
      final file = File(
        '${folder.path}/${exportFileName(source.group.name, today(), extension)}',
      );
      await file.writeAsBytes(bytes, flush: true);
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path, mimeType: mimeType)],
          subject: source.group.name,
          // Where the share sheet points on iPads.
          sharePositionOrigin: box == null
              ? null
              : box.localToGlobal(Offset.zero) & box.size,
        ),
      );
    } on Object catch (error, stack) {
      messenger.showSnackBar(SnackBar(content: Text(l10n.exportFailed)));
      // A bug rather than a failure: report it, with the page usable.
      if (error is! Exception) Error.throwWithStackTrace(error, stack);
      debugPrint('Export failed: $error\n$stack');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _csv() {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    return _export(
      'csv',
      'text/csv',
      (source) async => utf8.encode(toCsv(source, l10n, locale)),
    );
  }

  Future<void> _pdf() {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    return _export('pdf', 'application/pdf', (source) async {
      return await reportPdf(
        source: source,
        balances: Balances.of(source.entries),
        l10n: l10n,
        locale: locale,
        fonts: ReportFonts(
          regular: await rootBundle.load(ReportFonts.assets.regular),
          bold: await rootBundle.load(ReportFonts.assets.bold),
          fallbackRegular: await rootBundle.load(
            ReportFonts.assets.fallbackRegular,
          ),
          fallbackBold: await rootBundle.load(ReportFonts.assets.fallbackBold),
        ),
        day: today(),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    // Kept listened to, so the streams run and `_source` gets their values;
    // a provider nobody listens to may be paused before its first one.
    final id = widget.groupId;
    ref
      ..watch(groupProvider(id))
      ..watch(membersProvider(id))
      ..watch(categoriesProvider(id))
      ..watch(minorUnitsProvider)
      ..watch(entriesProvider(id));
    return Wrap(
      spacing: 12,
      runSpacing: 8,
      children: [
        OutlinedButton.icon(
          onPressed: _busy ? null : _csv,
          icon: const Icon(Icons.table_chart_outlined),
          label: Text(l10n.exportCsv),
        ),
        OutlinedButton.icon(
          onPressed: _busy ? null : _pdf,
          icon: const Icon(Icons.picture_as_pdf_outlined),
          label: Text(l10n.exportReport),
        ),
      ],
    );
  }
}
