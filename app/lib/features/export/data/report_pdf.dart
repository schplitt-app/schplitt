import 'dart:typed_data';

import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:schplitt/core/format/dates.dart';
import 'package:schplitt/core/format/money.dart';
import 'package:schplitt/features/balances/domain/balances.dart';
import 'package:schplitt/features/entries/data/entries_repository.dart';
import 'package:schplitt/features/entries/presentation/labels.dart';
import 'package:schplitt/features/export/domain/group_export.dart';
import 'package:schplitt/l10n/app_localizations.dart';

// The web report's colours in light mode (web/src/app.css): paper is white.
const _ink = PdfColor.fromInt(0xff1d2321);
const _muted = PdfColor.fromInt(0xff5f6863);
const _line = PdfColor.fromInt(0xffdde1dc);
const _gets = PdfColor.fromInt(0xff1f6f5c);
const _owes = PdfColor.fromInt(0xffb4436c);

/// The report's TrueType fonts (`tool/make_report_fonts.sh`): the app's
/// own in two weights, and Noto Sans for what it has no glyphs for, such
/// as Greek and Cyrillic names. Static, as the `pdf` package draws only a
/// variable font's default instance.
class ReportFonts {
  const ReportFonts({
    required this.regular,
    required this.bold,
    required this.fallbackRegular,
    required this.fallbackBold,
  });

  /// Where the app keeps them.
  static const ({
    String regular,
    String bold,
    String fallbackRegular,
    String fallbackBold,
  })
  assets = (
    regular: 'assets/fonts/report/BricolageGrotesque-Regular.ttf',
    bold: 'assets/fonts/report/BricolageGrotesque-Bold.ttf',
    fallbackRegular: 'assets/fonts/report/NotoSans-Regular.ttf',
    fallbackBold: 'assets/fonts/report/NotoSans-Bold.ttf',
  );

  final ByteData regular;
  final ByteData bold;
  final ByteData fallbackRegular;
  final ByteData fallbackBold;
}

/// The group's report as a PDF (ADR 0006): the base currency, the period
/// and the total spent, the suggested transfers, the balances, and every
/// entry oldest first with its shares. [day] is the ISO day it is made on.
Future<Uint8List> reportPdf({
  required ExportSource source,
  required Balances balances,
  required AppLocalizations l10n,
  required String locale,
  required ReportFonts fonts,
  required String day,
}) {
  final group = source.group;
  final names = MemberNames(l10n, source.members, me: group.me);
  final baseDecimals = decimalsOf(source.minorUnits, group.baseCurrency);
  String baseMoney(int minor) =>
      formatMoney(minor, group.baseCurrency, baseDecimals, locale);
  String money(int minor, String currency) => formatMoney(
    minor,
    currency,
    decimalsOf(source.minorUnits, currency),
    locale,
  );
  String date(String iso) => DateFormat.yMd(locale).format(parseDay(iso));

  // One object per font: each one is embedded on its own.
  final regular = pw.Font.ttf(fonts.regular);
  final bold = pw.Font.ttf(fonts.bold);
  final fallbackRegular = pw.Font.ttf(fonts.fallbackRegular);
  final fallbackBold = pw.Font.ttf(fonts.fallbackBold);
  final base = pw.TextStyle(
    font: regular,
    fontBold: bold,
    fontFallback: [fallbackRegular],
    fontSize: 10,
    color: _ink,
  );
  pw.TextStyle strong(pw.TextStyle style) => style.copyWith(
    fontWeight: pw.FontWeight.bold,
    fontFallback: [fallbackBold],
  );
  final muted = base.copyWith(color: _muted);
  final small = muted.copyWith(fontSize: 8.5);
  pw.Widget heading(String text) => pw.Padding(
    padding: const pw.EdgeInsets.only(top: 18, bottom: 6),
    child: pw.Text(text, style: strong(base.copyWith(fontSize: 14))),
  );
  const cell = pw.EdgeInsets.symmetric(vertical: 4);
  const ruled = pw.BoxDecoration(
    border: pw.Border(bottom: pw.BorderSide(color: _line, width: 0.5)),
  );

  final entries = oldestFirst(source.entries);
  final span = period(entries);
  final transfers = balances.transfers();
  final rows = balanceRows(
    balances,
    [
      for (final m in exportMembers(group, source.members))
        if (!m.removed) m.id,
    ],
    [
      for (final m in source.members)
        if (m.removed) m.id,
    ],
  );

  pw.TableRow entryRow(Entry entry) {
    final (amount, currency, baseAmount, note) = switch (entry) {
      ExpenseEntry(:final expense) => (
        expense.amount,
        expense.currency,
        expense.baseAmount,
        expense.note,
      ),
      PaymentEntry(:final payment) => (
        payment.amount,
        payment.currency,
        payment.baseAmount,
        payment.note,
      ),
    };
    final detail = switch (entry) {
      ExpenseEntry(:final shares) => [
        entryCategory(l10n, entry, source.categories),
        shares
            .map((s) => '${names.name(s.memberId)} ${baseMoney(s.baseAmount)}')
            .join(' · '),
      ].where((part) => part.isNotEmpty).join(' – '),
      PaymentEntry() => l10n.entryPayment,
    };
    final description = pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(entryDescription(l10n, entry, names), style: base),
        if (detail.isNotEmpty) pw.Text(detail, style: small),
        if (note != null && note.isNotEmpty) pw.Text(note, style: small),
      ],
    );
    return pw.TableRow(
      decoration: ruled,
      children: [
        pw.Padding(padding: cell, child: pw.Text(date(entry.date))),
        pw.Padding(
          padding: cell.copyWith(left: 8, right: 8),
          child: description,
        ),
        pw.Padding(
          padding: cell.copyWith(right: 8),
          child: pw.Text(payerNames(entry, names)),
        ),
        pw.Padding(
          padding: cell,
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.end,
            children: [
              pw.Text(money(amount, currency)),
              if (currency != group.baseCurrency)
                pw.Text(baseMoney(baseAmount), style: small),
            ],
          ),
        ),
      ],
    );
  }

  final document = pw.Document(title: '${l10n.reportTitle} – ${group.name}')
    ..addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(15 * PdfPageFormat.mm),
        theme: pw.ThemeData.withFont(
          base: regular,
          bold: bold,
          fontFallback: [fallbackRegular],
        ),
        // Long groups need many pages; the package stops at 20 otherwise.
        maxPages: 1000,
        footer: (context) => pw.Align(
          alignment: pw.Alignment.centerRight,
          child: pw.Text(
            l10n.reportPage(context.pageNumber, context.pagesCount),
            style: small,
          ),
        ),
        build: (context) => [
          pw.DefaultTextStyle(
            style: base,
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(l10n.reportTitle.toUpperCase(), style: small),
                pw.Text(group.name, style: strong(base.copyWith(fontSize: 22))),
                pw.SizedBox(height: 6),
                pw.Text(l10n.groupSettlesIn(group.baseCurrency), style: muted),
                if (span != null)
                  pw.Text(
                    '${l10n.filterPeriod}: '
                    '${l10n.reportPeriod(date(span.from), date(span.to))}',
                    style: muted,
                  ),
                pw.Text(
                  '${l10n.statsTotalGroup}: ${baseMoney(totalSpent(entries))}',
                  style: muted,
                ),
                pw.Text(l10n.reportCreated(date(day)), style: small),
                if (balances.estimated)
                  pw.Padding(
                    padding: const pw.EdgeInsets.only(top: 6),
                    child: pw.Text(l10n.balancesEstimated, style: small),
                  ),
              ],
            ),
          ),
          heading(l10n.transfersTitle),
          if (transfers.isEmpty)
            pw.Text(l10n.transfersNone, style: muted)
          else
            for (final transfer in transfers)
              pw.Padding(
                padding: const pw.EdgeInsets.symmetric(vertical: 2),
                child: pw.Row(
                  children: [
                    pw.Expanded(
                      child: pw.Text(
                        '${names.name(transfer.from)} → '
                        '${names.name(transfer.to)}',
                      ),
                    ),
                    pw.Text(baseMoney(transfer.amount)),
                  ],
                ),
              ),
          heading(l10n.balancesTitle),
          for (final (id, amount) in rows)
            pw.Container(
              decoration: ruled,
              padding: cell,
              child: pw.Row(
                children: [
                  pw.Expanded(child: pw.Text(names.name(id))),
                  pw.Text(
                    baseMoney(amount),
                    style: base.copyWith(
                      color: amount > 0
                          ? _gets
                          : amount < 0
                          ? _owes
                          : _ink,
                    ),
                  ),
                ],
              ),
            ),
          heading(l10n.reportEntries),
          if (entries.isEmpty)
            pw.Text(l10n.reportNoEntries, style: muted)
          else
            pw.Table(
              columnWidths: const {
                0: pw.IntrinsicColumnWidth(),
                1: pw.FlexColumnWidth(),
                2: pw.FractionColumnWidth(0.2),
                3: pw.IntrinsicColumnWidth(),
              },
              children: [
                pw.TableRow(
                  repeat: true,
                  decoration: const pw.BoxDecoration(
                    border: pw.Border(
                      bottom: pw.BorderSide(color: _line, width: 1.5),
                    ),
                  ),
                  children: [
                    for (final (text, padding, align) in [
                      (l10n.exportColumnDate, cell, null),
                      (
                        l10n.exportColumnDescription,
                        cell.copyWith(left: 8, right: 8),
                        null,
                      ),
                      (l10n.exportColumnPaidBy, cell.copyWith(right: 8), null),
                      (l10n.exportColumnAmount, cell, pw.TextAlign.right),
                    ])
                      pw.Padding(
                        padding: padding,
                        child: pw.Text(text, style: muted, textAlign: align),
                      ),
                  ],
                ),
                for (final entry in entries) entryRow(entry),
              ],
            ),
        ],
      ),
    );
  return document.save();
}
