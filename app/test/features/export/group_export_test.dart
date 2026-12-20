import 'dart:convert';
// The CSV lines are long; adjacent strings split them without spaces.
// ignore_for_file: missing_whitespace_between_adjacent_strings
// ignore_for_file: no_adjacent_strings_in_list

import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:schplitt/core/db/app_database.dart';
import 'package:schplitt/features/balances/domain/balances.dart';
import 'package:schplitt/features/entries/data/entries_repository.dart';
import 'package:schplitt/features/export/data/report_pdf.dart';
import 'package:schplitt/features/export/domain/group_export.dart';
import 'package:schplitt/l10n/app_localizations.dart';

// The same group as the web app's export test (web/src/lib/features/
// export/export.test.ts, ADR 0006): both must write the same CSV.
void main() {
  final de = lookupAppLocalizations(const Locale('de'));
  final en = lookupAppLocalizations(const Locale('en'));

  MemberRow member(String id, String name, {bool removed = false}) => MemberRow(
    id: id,
    groupId: 'g',
    displayName: name,
    role: 'member',
    placeholder: false,
    removed: removed,
    version: 1,
  );

  final group = GroupRow(
    id: 'g',
    name: 'Urlaub Rom',
    baseCurrency: 'EUR',
    version: 1,
    me: 'a',
    myRole: 'owner',
    membersCanInvite: true,
    membersCanManageMembers: true,
    membersCanEditAllEntries: true,
    builtInCategoriesDeletable: true,
    local: false,
    pulledAt: DateTime.utc(2026),
  );
  final members = [
    member('c', 'Cleo, die Große', removed: true),
    member('b', 'Ben'),
    member('a', 'Anna'),
  ];
  const categories = [
    CategoryRow(id: 'k1', groupId: 'g', key: 'restaurants', version: 1),
  ];

  PayerRow payer(String expense, String id, int amount, [int? base]) =>
      PayerRow(
        expenseId: expense,
        memberId: id,
        amount: amount,
        baseAmount: base ?? amount,
      );
  ShareRow share(String expense, String id, int amount, [int? base]) =>
      ShareRow(
        expenseId: expense,
        memberId: id,
        amount: amount,
        baseAmount: base ?? amount,
      );

  final dinner = ExpenseEntry(
    const ExpenseRow(
      id: 'e1',
      groupId: 'g',
      title: 'Abendessen',
      categoryId: 'k1',
      spentOn: '2026-07-02',
      amount: 9000,
      currency: 'EUR',
      baseAmount: 9000,
      splitMethod: 'equal',
      note: 'mit "Dessert"',
      version: 1,
    ),
    [payer('e1', 'a', 6000), payer('e1', 'b', 3000)],
    [share('e1', 'a', 3000), share('e1', 'b', 3000), share('e1', 'c', 3000)],
    pending: false,
  );
  final train = ExpenseEntry(
    const ExpenseRow(
      id: 'e2',
      groupId: 'g',
      title: '=HYPERLINK("x")',
      spentOn: '2026-07-01',
      amount: 2000,
      currency: 'CHF',
      exchangeRate: '1.05',
      baseAmount: 2100,
      splitMethod: 'equal',
      version: 1,
    ),
    [payer('e2', 'c', 2000, 2100)],
    [share('e2', 'a', 1000, 1050), share('e2', 'c', 1000, 1050)],
    pending: false,
  );
  const payment = PaymentEntry(
    PaymentRow(
      id: 'p1',
      groupId: 'g',
      fromMemberId: 'b',
      toMemberId: 'a',
      amount: 1500,
      currency: 'EUR',
      baseAmount: 1500,
      paidOn: '2026-07-03',
      version: 1,
    ),
    pending: false,
  );

  ExportSource source(List<Entry> entries) => ExportSource(
    group: group,
    members: members,
    categories: categories,
    minorUnits: const {'EUR': 2, 'CHF': 2},
    entries: entries,
  );
  // Newest first, as the store lists them.
  final entries = <Entry>[payment, dinner, train];

  test('balanceChange credits payers and senders, debits shares', () {
    expect(balanceChange(dinner, 'a'), 3000);
    expect(balanceChange(dinner, 'b'), 0);
    expect(balanceChange(dinner, 'c'), -3000);
    expect(balanceChange(payment, 'b'), 1500);
    expect(balanceChange(payment, 'a'), -1500);
    expect(balanceChange(payment, 'c'), 0);
  });

  test('exportMembers lists the user, the others by name, removed last', () {
    expect(exportMembers(group, members).map((m) => m.id), ['a', 'b', 'c']);
  });

  test('writes German with semicolons and decimal commas', () {
    expect(toCsv(source(entries), de, 'de').split('\r\n'), [
      '\uFEFFDatum;Art;Beschreibung;Kategorie;Bezahlt von;Betrag;Währung;Kurs;'
          'Betrag in EUR;Anna;Ben;"Cleo, die Große (ausgetreten)";Notiz',
      '2026-07-01;Ausgabe;"\'=HYPERLINK(""x"")";;'
          '"Cleo, die Große (ausgetreten)";20,00;CHF;1,05;21,00;-10,50;0,00;'
          '10,50;',
      '2026-07-02;Ausgabe;Abendessen;Restaurant & Café;"Anna, Ben";90,00;EUR;;'
          '90,00;30,00;0,00;-30,00;"mit ""Dessert"""',
      '2026-07-03;Zahlung;Ben an Anna;;Ben;15,00;EUR;;15,00;-15,00;15,00;0,00;',
      'Saldo;;;;;;;;;4,50;15,00;-19,50;',
      '',
    ]);
  });

  test('writes English with commas and decimal points', () {
    final lines = toCsv(source(entries), en, 'en').split('\r\n');
    expect(
      lines[0],
      '\uFEFFDate,Type,Description,Category,Paid by,Amount,Currency,Rate,'
      'Amount in EUR,Anna,Ben,"Cleo, die Große (left)",Note',
    );
    expect(lines[4], 'Balance,,,,,,,,,4.50,15.00,-19.50,');
  });

  test('defuses every formula start', () {
    for (final start in ['=', '+', '-', '@', '\t', '\r']) {
      final entry = ExpenseEntry(
        dinner.expense.copyWith(title: '${start}1'),
        dinner.payers,
        dinner.shares,
        pending: false,
      );
      final row = toCsv(source([entry]), de, 'de').split('\r\n')[1];
      expect(row, anyOf(contains(";'${start}1;"), contains(';"\'${start}1";')));
    }
  });

  test('exportFileName keeps letters and digits of any script', () {
    expect(
      exportFileName('Urlaub: Rom/Neapel 2026!', '2026-11-21', 'csv'),
      'Urlaub-Rom-Neapel-2026-2026-11-21.csv',
    );
    expect(
      exportFileName('Ferien Zürich ☀', '2026-11-21', 'pdf'),
      'Ferien-Zürich-2026-11-21.pdf',
    );
    expect(
      exportFileName('../..', '2026-11-21', 'csv'),
      'schplitt-2026-11-21.csv',
    );
    expect(
      exportFileName('हिन्दी', '2026-11-21', 'csv'),
      'हिन्दी-2026-11-21.csv',
    );
    final long = 'a' * 59;
    expect(
      exportFileName('$long Trip', '2026-11-21', 'csv'),
      '$long-2026-11-21.csv',
    );
    // U+20000 is a letter outside the BMP: two UTF-16 units.
    expect(
      exportFileName('$long\u{20000}\u{20000}', '2026-11-21', 'csv'),
      '$long\u{20000}-2026-11-21.csv',
    );
  });

  test('period and totalSpent', () {
    expect(period(entries), (from: '2026-07-01', to: '2026-07-03'));
    expect(period(const []), isNull);
    expect(totalSpent(entries), 11100);
  });

  test('reportPdf embeds the fallback only for other scripts', () async {
    await initializeDateFormatting('de');
    ByteData font(String path) =>
        ByteData.sublistView(File(path).readAsBytesSync());
    const assets = ReportFonts.assets;
    final fonts = ReportFonts(
      regular: font(assets.regular),
      bold: font(assets.bold),
      fallbackRegular: font(assets.fallbackRegular),
      fallbackBold: font(assets.fallbackBold),
    );
    Future<String> pdfOf(ExportSource source) async => latin1.decode(
      await reportPdf(
        source: source,
        balances: Balances.of(source.entries),
        l10n: de,
        locale: 'de',
        fonts: fonts,
        day: '2026-11-21',
      ),
    );
    final latin = source(entries);
    final cyrillic = ExportSource(
      group: group.copyWith(name: 'Поездка в Рим'),
      members: latin.members,
      categories: latin.categories,
      minorUnits: latin.minorUnits,
      entries: latin.entries,
    );

    expect(await pdfOf(latin), isNot(contains('NotoSans')));
    expect(await pdfOf(latin), contains('BricolageGrotesque-12ptBold'));
    expect(await pdfOf(cyrillic), contains('NotoSans-Bold'));
  });

  test(
    'reportPdf draws a PDF with the report fonts, also over many pages',
    () async {
      await initializeDateFormatting('de');
      ByteData font(String path) =>
          ByteData.sublistView(File(path).readAsBytesSync());
      const assets = ReportFonts.assets;
      final many = [
        for (var i = 0; i < 400; i++)
          ExpenseEntry(
            dinner.expense.copyWith(id: 'e$i'),
            dinner.payers,
            dinner.shares,
            pending: false,
          ),
      ];
      final bytes = await reportPdf(
        source: source([...entries, ...many]),
        balances: Balances.of([...entries, ...many]),
        l10n: de,
        locale: 'de',
        fonts: ReportFonts(
          regular: font(assets.regular),
          bold: font(assets.bold),
          fallbackRegular: font(assets.fallbackRegular),
          fallbackBold: font(assets.fallbackBold),
        ),
        day: '2026-11-21',
      );
      expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
      expect(bytes.length, greaterThan(10000));
    },
  );
}
