import 'package:built_value/serializer.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:schplitt/core/db/app_database.dart';
import 'package:schplitt/core/sync/sync_controller.dart';
import 'package:schplitt/core/sync/sync_store.dart';
import 'package:schplitt/features/activity/data/activity_repository.dart';
import 'package:schplitt/features/activity/presentation/activity_lines.dart';
import 'package:schplitt/features/groups/presentation/group_page.dart';
import 'package:schplitt/l10n/app_localizations.dart';
import 'package:schplitt_api/schplitt_api.dart';

import '../../helpers/fake_sync.dart';
import '../../helpers/fakes.dart';
import '../../helpers/pump_app.dart';
import '../../helpers/sync_fixtures.dart';

final Map<String, Object?> _dinner = {
  'type': 'expense',
  'title': 'Abendessen',
  'categoryId': uuid(50),
  'spentOn': '2026-11-01',
  'amount': 9000,
  'currency': 'EUR',
  'baseAmount': 9000,
  'splitMethod': 'equal',
  'payers': [
    {'memberId': alice, 'amount': 9000},
  ],
  'shares': [
    {'memberId': alice, 'amount': 4500, 'value': null},
    {'memberId': bruno, 'amount': 4500, 'value': null},
  ],
};

Map<String, Object?> _activity(
  int id, {
  required Map<String, Object?> after,
  Map<String, Object?>? before,
  String event = 'changed',
  String? actor,
  String? object,
  Map<String, Object?>? agent,
  List<String> changes = const [],
}) => {
  'id': id,
  'at': '2026-11-21T13:05:00Z',
  'actorId': actor ?? bruno,
  'agent': agent,
  'event': event,
  'objectId': object ?? uuid(10),
  'before': before,
  'after': after,
  'changes': changes,
};

/// A page with one activity of every kind, as the server sends it.
Map<String, Object?> _pageJson({String? nextCursor}) => {
  'activities': [
    _activity(
      9,
      agent: {'kind': 'app', 'name': 'Claude (claude.ai)'},
      before: {..._dinner, 'amount': 8000, 'baseAmount': 8000},
      after: {
        ..._dinner,
        'title': 'Pizza',
        'categoryId': uuid(51),
        'splitMethod': 'shares',
        'payers': [
          {'memberId': alice, 'amount': 5000},
          {'memberId': carla, 'amount': 4000},
        ],
        'shares': [
          {'memberId': alice, 'amount': 6000, 'value': 2},
          {'memberId': bruno, 'amount': 3000, 'value': 1},
        ],
        'note': 'Mit Dessert',
      },
      changes: ['title', 'category', 'amount', 'payers', 'shares', 'note'],
    ),
    _activity(
      8,
      event: 'deleted',
      actor: alice,
      agent: {'kind': 'key', 'name': null},
      object: uuid(20),
      after: {
        'type': 'payment',
        'fromMemberId': bruno,
        'toMemberId': alice,
        'amount': 3000,
        'currency': 'CHF',
        'exchangeRate': '0.95',
        'baseAmount': 3158,
        'paidOn': '2026-11-03',
      },
    ),
    _activity(
      7,
      event: 'removed',
      actor: alice,
      object: carla,
      after: {
        'type': 'member',
        'name': 'Carla',
        'role': 'member',
        'placeholder': true,
      },
    ),
    _activity(
      6,
      before: {'type': 'category', 'name': 'Fuel'},
      after: {'type': 'category', 'name': 'Skipass'},
      object: uuid(51),
      changes: ['name'],
    ),
    _activity(
      5,
      before: {
        'type': 'group',
        'name': 'Rom',
        'baseCurrency': 'EUR',
        'membersCanInvite': true,
        'membersCanManageMembers': true,
        'membersCanEditAllEntries': true,
      },
      after: {
        'type': 'group',
        'name': 'Rom',
        'baseCurrency': 'EUR',
        'membersCanInvite': true,
        'membersCanManageMembers': true,
        'membersCanEditAllEntries': false,
      },
      object: groupId,
      changes: ['membersCanEditAllEntries'],
    ),
  ],
  'nextCursor': nextCursor,
  'members': [
    {'id': carla, 'displayName': 'Carla', 'removed': true},
  ],
  'categories': [
    {'id': uuid(51), 'name': 'Skipass', 'version': 2},
  ],
};

ActivityPageResponse _page({String? nextCursor}) =>
    standardSerializers.deserialize(
          _pageJson(nextCursor: nextCursor),
          specifiedType: const FullType(ActivityPageResponse),
        )!
        as ActivityPageResponse;

void main() {
  final de = lookupAppLocalizations(const Locale('de'));

  setUpAll(() => initializeDateFormatting('de'));

  group('describeActivity', () {
    final names = ActivityNames(
      l10n: de,
      group: GroupRow(
        id: groupId,
        name: 'Rom',
        baseCurrency: 'EUR',
        version: 1,
        me: alice,
        myRole: 'owner',
        membersCanInvite: true,
        membersCanManageMembers: true,
        membersCanEditAllEntries: true,
        builtInCategoriesDeletable: true,
        local: false,
        pulledAt: DateTime.utc(2026),
      ),
      members: [
        MemberRow(
          id: alice,
          groupId: groupId,
          displayName: 'Alice',
          role: 'owner',
          placeholder: false,
          removed: false,
          version: 1,
        ),
        MemberRow(
          id: bruno,
          groupId: groupId,
          displayName: 'Bruno',
          role: 'member',
          placeholder: false,
          removed: false,
          version: 1,
        ),
      ],
      categories: [
        CategoryRow(
          id: uuid(50),
          groupId: groupId,
          key: 'restaurants',
          version: 1,
        ),
      ],
      minorUnits: const {'EUR': 2, 'CHF': 2},
      locale: 'de',
    )..learn(_page());
    final lines = [
      for (final activity in _page().activities)
        describeActivity(names, activity),
    ];

    test('reads every kind of snapshot the server sends', () {
      expect(lines.map((line) => line.headline), [
        'Ausgabe geändert: „Pizza“',
        'Zahlung gelöscht: Bruno an Alice',
        'Entfernt: Carla (ausgetreten)',
        'Kategorie umbenannt: „Skipass“',
        'Einstellungen geändert',
      ]);
    });

    test('a deleted account leaves a placeholder', () {
      final activity =
          standardSerializers.deserialize(
                _activity(
                  10,
                  event: 'account_deleted',
                  object: bruno,
                  after: {
                    'type': 'member',
                    'name': 'Bruno',
                    'role': 'member',
                    'placeholder': true,
                  },
                ),
                specifiedType: const FullType(ActivityResponse),
              )!
              as ActivityResponse;
      expect(
        describeActivity(names, activity).headline,
        'Konto gelöscht: Bruno bleibt als Person ohne Konto',
      );
    });

    test('built-in categories go and come back by their name', () {
      String headline(String event) {
        final activity =
            standardSerializers.deserialize(
                  _activity(
                    11,
                    event: event,
                    after: {
                      'type': 'category',
                      'name': 'groceries',
                      'key': 'groceries',
                    },
                  ),
                  specifiedType: const FullType(ActivityResponse),
                )!
                as ActivityResponse;
        return describeActivity(names, activity).headline;
      }

      expect(headline('deleted'), 'Kategorie gelöscht: „Lebensmittel“');
      expect(
        headline('created'),
        'Kategorie wiederhergestellt: „Lebensmittel“',
      );
    });

    test('lists the changed fields with old and new values', () {
      expect(lines[0].changes, [
        (label: 'Titel', before: '„Abendessen“', after: '„Pizza“'),
        (label: 'Kategorie', before: 'Restaurant & Café', after: 'Skipass'),
        (label: 'Betrag', before: '80,00 €', after: '90,00 €'),
        (
          label: 'Bezahlt von',
          before: 'Alice',
          after: 'Alice 50,00 €, Carla (ausgetreten) 40,00 €',
        ),
        (
          label: 'Aufgeteilt auf',
          before: 'Alice, Bruno · Gleich',
          after: 'Alice 2, Bruno 1 · Anteile',
        ),
        (label: 'Notiz', before: 'keine', after: '„Mit Dessert“'),
      ]);
      expect(lines[4].changes, [
        (label: 'Alle Einträge bearbeiten', before: 'ja', after: 'nein'),
      ]);
    });

    test('says who acted, through which AI app or key, and sums up what '
        'was deleted', () {
      expect(lines[0].by, 'von Bruno über Claude (claude.ai)');
      expect(lines[1].by, 'von dir über einen KI-Schlüssel');
      expect(lines[2].by, isNot(contains('über')));
      expect(lines[1].summary, '30,00 CHF (31,58 €)');
      expect(lines[0].summary, isNull);
    });
  });

  group('ActivityTab', () {
    late AppDatabase db;

    setUp(() async {
      db = memoryDatabase();
      final store = SyncStore(db);
      await store.replaceCurrencies([]);
      await store.applyPull(pullOf(pullJson(complete: true)));
    });
    tearDown(() => db.close());

    Future<void> pumpActivity(
      WidgetTester tester,
      Future<ActivityPageResponse> Function() first,
    ) async {
      await tester.pumpApp(
        GroupPage(groupId: groupId),
        overrides: [
          databaseProvider.overrideWithValue(db),
          signedIn,
          syncControllerProvider.overrideWith(
            () => FakeSyncController(() async {}),
          ),
          activityPageProvider.overrideWith((ref, _) => first()),
        ],
      );
      await tester.pumpAndSettle();
      // In the app bar, next to the settings.
      await tester.tap(find.byTooltip('Verlauf'));
      await tester.pumpAndSettle();
    }

    testWidgets('shows who changed what', (tester) async {
      await pumpActivity(tester, () async => _page());

      expect(find.text('Ausgabe geändert: „Pizza“'), findsOneWidget);
      expect(find.textContaining('Samstag, 21. November'), findsOneWidget);
      expect(find.textContaining('von Bruno · '), findsWidgets);
    });

    testWidgets('keeps the list when refreshing fails', (tester) async {
      var calls = 0;
      await pumpActivity(tester, () {
        calls++;
        return calls == 1
            ? Future.value(_page())
            : Future.error(
                DioException(
                  requestOptions: RequestOptions(),
                  type: DioExceptionType.connectionError,
                ),
              );
      });

      await tester.fling(
        find.text('Ausgabe geändert: „Pizza“'),
        const Offset(0, 400),
        1000,
      );
      await tester.pumpAndSettle();

      expect(calls, 2);
      expect(find.text('Ausgabe geändert: „Pizza“'), findsOneWidget);
      expect(find.byType(SnackBar), findsOneWidget);
    });

    testWidgets('says it needs a connection', (tester) async {
      await pumpActivity(
        tester,
        () => Future.error(
          DioException(
            requestOptions: RequestOptions(),
            type: DioExceptionType.connectionError,
          ),
        ),
      );

      expect(find.byIcon(Icons.cloud_off_outlined), findsOneWidget);
      expect(find.text('Erneut versuchen'), findsOneWidget);
    });
  });
}
