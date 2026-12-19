import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:schplitt/core/db/app_database.dart';
import 'package:schplitt/core/sync/receipt_files.dart';
import 'package:schplitt/core/sync/sync_controller.dart';
import 'package:schplitt/core/sync/sync_service.dart';
import 'package:schplitt/core/sync/sync_store.dart';
import 'package:schplitt/features/balances/data/reminders_repository.dart';
import 'package:schplitt/features/entries/data/entry_writer.dart';
import 'package:schplitt/features/groups/data/local_groups.dart';
import 'package:schplitt/features/groups/presentation/group_page.dart';
import 'package:schplitt/features/invites/data/invites_repository.dart';
import 'package:schplitt/features/members/data/group_admin.dart';
import 'package:schplitt_api/schplitt_api.dart';

import '../../helpers/fake_http.dart';
import '../../helpers/fake_rates.dart';
import '../../helpers/fake_sync.dart';
import '../../helpers/fakes.dart';
import '../../helpers/pump_app.dart';
import '../../helpers/sync_fixtures.dart';

void main() {
  late AppDatabase db;
  late SyncStore store;
  late FakeReminders reminders;
  late ResponseBody Function(RequestOptions) answer;

  /// Alice paid 90 € for three; Carla paid Alice back 10 €.
  Future<void> seed({String myRole = 'owner', bool placeholder = false}) async {
    await store.replaceCurrencies([]);
    await store.applyPull(
      pullOf(
        pullJson(
          group: groupJson(
            members: [
              memberJson(alice, 'Alice', role: myRole),
              memberJson(bruno, 'Bruno', role: 'owner'),
              {...memberJson(carla, 'Carla'), 'placeholder': placeholder},
            ],
          ),
          expenses: [
            expenseJson(
              uuid(10),
              amount: 9000,
              shares: {alice: 3000, bruno: 3000, carla: 3000},
            ),
          ],
          payments: [
            paymentJson(uuid(20), from: carla, to: alice, amount: 1000),
          ],
          complete: true,
        ),
      ),
    );
  }

  setUp(() {
    db = memoryDatabase();
    store = SyncStore(db);
    reminders = FakeReminders();
    answer = (_) => throw StateError('offline');
  });
  tearDown(() => db.close());

  Future<void> pumpGroup(WidgetTester tester) async {
    await tester.pumpApp(
      GroupPage(groupId: groupId),
      size: const Size(400, 1200),
      overrides: [
        databaseProvider.overrideWithValue(db),
        signedIn,
        syncControllerProvider.overrideWith(
          () => FakeSyncController(() async {}),
        ),
        ecbRatesProvider.overrideWithValue(OfflineRates()),
        openInvitesProvider.overrideWith((ref, groupId) async => []),
        remindersRepositoryProvider.overrideWithValue(reminders),
        receiptFilesProvider.overrideWithValue(noReceiptFiles()),
        groupAdminProvider.overrideWith((ref) {
          final api = fakeApi(FakeHttp((options) => answer(options)));
          return GroupAdmin(
            db,
            store,
            api,
            SyncService(store, api),
            LocalGroups(db, store),
          );
        }),
      ],
    );
    await tester.pumpAndSettle();
  }

  String nb(String text) => text.replaceAll(' €', '\u00a0€');

  testWidgets('shows four fixed tabs, the activity in the app bar', (
    tester,
  ) async {
    await seed();
    await pumpGroup(tester);

    for (final tab in ['Ausgaben', 'Salden', 'Statistik', 'Mitglieder']) {
      expect(find.widgetWithText(Tab, tab), findsOne);
    }
    expect(find.widgetWithText(Tab, 'Verlauf'), findsNothing);
    expect(find.byTooltip('Verlauf'), findsOne);

    await tester.tap(find.text('Mitglieder'));
    await tester.pumpAndSettle();
    expect(find.text('Bruno'), findsOne);
    expect(find.text('Du'), findsOne);
    expect(find.text('Einladen'), findsOne);
  });

  testWidgets('one button adds an expense or, switched, a payment', (
    tester,
  ) async {
    await seed();
    await pumpGroup(tester);

    await tester.tap(find.text('Eintragen'));
    await tester.pumpAndSettle();
    expect(find.text('Ausgabe erfassen'), findsOne);
    await tester.tap(find.text('Zahlung'));
    await tester.pumpAndSettle();
    expect(find.text('Zahlung erfassen'), findsOne);
    expect(find.textContaining('Geld, das eine Person'), findsOne);
    await tester.tap(find.text('Ausgabe'));
    await tester.pumpAndSettle();
    expect(find.text('Ausgabe erfassen'), findsOne);
  });

  testWidgets('the buttons follow the swipe between tabs', (tester) async {
    await seed();
    await pumpGroup(tester);
    Finder add() => find.text('Eintragen', skipOffstage: false);
    double opacity() => tester
        .widget<Opacity>(
          find.ancestor(of: add(), matching: find.byType(Opacity)),
        )
        .opacity;

    final drag = await tester.startGesture(const Offset(300, 600));
    await drag.moveBy(const Offset(-40, 0));
    await drag.moveBy(const Offset(-40, 0));
    await tester.pump();
    expect(opacity(), inExclusiveRange(0, 1));
    await drag.moveBy(const Offset(-120, 0));
    await tester.pump();
    expect(add(), findsNothing);
    // Back again: the button returns before the swipe ends.
    await drag.moveBy(const Offset(200, 0));
    await tester.pump();
    expect(opacity(), 1);
    await drag.up();
    await tester.pumpAndSettle();
    expect(find.text('Eintragen'), findsOne);
  });

  testWidgets("shows the user's balance above the entries", (tester) async {
    await seed();
    await pumpGroup(tester);

    expect(find.text(nb('Du bekommst 50,00 €')), findsOneWidget);
    await tester.tap(find.text('Abrechnen'));
    await tester.pumpAndSettle();
    expect(find.text('So wird abgerechnet'), findsOneWidget);
  });

  testWidgets('suggests transfers and records one as paid', (tester) async {
    await seed();
    await pumpGroup(tester);
    await tester.tap(find.text('Salden'));
    await tester.pumpAndSettle();

    // Bruno owes 30 €, Carla 20 €; both to the user.
    expect(find.text(nb('30,00 €')), findsWidgets);
    expect(find.text(nb('20,00 €')), findsWidgets);
    expect(find.text('bekommt'), findsOneWidget);
    expect(find.text('schuldet'), findsNWidgets(2));

    await tester.tap(find.text('Als bezahlt erfassen').first);
    await tester.pumpAndSettle();
    expect(find.textContaining('vorausgefüllt'), findsOneWidget);
    expect(find.widgetWithText(TextField, '30,00'), findsOneWidget);

    await tester.tap(find.text('Speichern'));
    await tester.pumpAndSettle();
    final [row] = await db.select(db.outbox).get();
    final payment = (jsonDecode(row.body) as Map)['payment'] as Map;
    expect(payment['fromMemberId'], bruno);
    expect(payment['toMemberId'], alice);
    expect(payment['amount'], 3000);
    // Bruno is settled now, only Carla's transfer is left.
    expect(find.text('Als bezahlt erfassen'), findsOneWidget);
  });

  testWidgets('reminds a member who owes the user, once a day', (tester) async {
    await seed(placeholder: true);
    await pumpGroup(tester);
    await tester.tap(find.text('Salden'));
    await tester.pumpAndSettle();

    // Carla is a placeholder: only Bruno can be reminded.
    expect(find.text('Erinnern'), findsOneWidget);
    expect(find.text('Alle um Ausgleich bitten'), findsOneWidget);
    await tester.tap(find.text('Erinnern'));
    await tester.pumpAndSettle();

    expect(reminders.sent, [bruno]);
    expect(find.text('Erinnerung an Bruno gesendet.'), findsOneWidget);
    expect(find.text('Erinnert vor 1 Minute'), findsOneWidget);
    expect(find.text('Erinnern'), findsNothing);
    expect(
      find.text('Du hast in den letzten 24 Stunden alle erinnert.'),
      findsOneWidget,
    );
  });

  testWidgets('says that reminding needs a connection', (tester) async {
    await seed();
    reminders.offline = true;
    await pumpGroup(tester);
    await tester.tap(find.text('Salden'));
    await tester.pumpAndSettle();

    expect(find.text('Erinnern'), findsNothing);
    expect(find.text('Erinnern geht nur online.'), findsOneWidget);
  });

  testWidgets('offers no payment for members the store does not know', (
    tester,
  ) async {
    await store.replaceCurrencies([]);
    await store.applyPull(
      pullOf(
        pullJson(
          expenses: [
            expenseJson(uuid(10), shares: {alice: 2000, uuid(9): 2000}),
          ],
          complete: true,
        ),
      ),
    );
    await pumpGroup(tester);
    await tester.tap(find.text('Salden'));
    await tester.pumpAndSettle();

    expect(find.text('?'), findsWidgets);
    expect(find.text('Als bezahlt erfassen'), findsNothing);
  });

  testWidgets('owners see what they may do to each member', (tester) async {
    await seed(placeholder: true);
    await pumpGroup(tester);
    await tester.tap(find.text('Mitglieder'));
    await tester.pumpAndSettle();

    expect(find.text('ohne Konto'), findsOneWidget);
    await tester.tap(find.byTooltip('Aktionen für Carla'));
    await tester.pumpAndSettle();
    expect(find.text('Umbenennen'), findsOneWidget);
    expect(find.text('Entfernen'), findsOneWidget);
    await tester.tapAt(Offset.zero);
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Aktionen für Bruno'));
    await tester.pumpAndSettle();
    expect(find.text('Admin-Rechte entziehen'), findsOneWidget);
  });

  testWidgets('members without rights get no actions', (tester) async {
    await seed(myRole: 'member');
    await db
        .update(db.groups)
        .write(const GroupsCompanion(membersCanManageMembers: Value(false)));
    await pumpGroup(tester);
    await tester.tap(find.text('Mitglieder'));
    await tester.pumpAndSettle();

    expect(find.byType(PopupMenuButton<Object>), findsNothing);
    expect(find.text('Person ohne Konto'), findsNothing);
  });

  testWidgets('adds a person without an account offline', (tester) async {
    await seed();
    await pumpGroup(tester);
    await tester.tap(find.text('Mitglieder'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Person ohne Konto'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), 'Dario');
    await tester.tap(find.text('Hinzufügen'));
    await tester.pumpAndSettle();

    expect(find.text('Dario'), findsOneWidget);
    expect(find.byTooltip('Noch nicht übertragen'), findsOneWidget);
    // Not known to the server yet: nothing to change.
    expect(find.byTooltip('Aktionen für Dario'), findsNothing);
  });

  Future<void> openSettings(WidgetTester tester, [String? topic]) async {
    await tester.tap(find.byTooltip('Gruppeneinstellungen'));
    await tester.pumpAndSettle();
    if (topic == null) return;
    await tester.tap(find.text(topic));
    await tester.pumpAndSettle();
  }

  testWidgets('settings are read-only for members', (tester) async {
    await seed(myRole: 'member');
    await pumpGroup(tester);
    await openSettings(tester);

    // Categories and leaving are for every member.
    expect(find.text('Kategorien'), findsOne);
    expect(find.text('Gruppe verlassen'), findsOne);
    expect(find.text('Gruppe löschen'), findsNothing);

    await tester.tap(find.text('Allgemein'));
    await tester.pumpAndSettle();
    expect(find.text('Nur Admins ändern diese Einstellungen.'), findsOne);
    expect(find.text('Rom 2027'), findsOne);
    expect(find.byType(TextFormField), findsNothing);
    expect(find.text('Speichern'), findsNothing);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Rechte'));
    await tester.pumpAndSettle();
    expect(find.text('Erlaubt'), findsOne);
    expect(find.text('Nicht erlaubt'), findsNWidgets(2));
    expect(find.byType(Switch), findsNothing);
  });

  testWidgets('a change to the rights applies at once', (tester) async {
    await seed();
    final changes = <Object?>[];
    answer = (options) {
      if (options.method == 'PATCH') changes.add(options.data);
      return jsonResponse({
        ...groupJson(),
        'version': 2,
        'permissions': {
          'membersCanInvite': false,
          'membersCanManageMembers': false,
          'membersCanEditAllEntries': false,
        },
      });
    };
    await pumpGroup(tester);
    await openSettings(tester, 'Rechte');
    expect(find.text('Speichern'), findsNothing);

    await tester.tap(find.text('Leute einladen'));
    await tester.pumpAndSettle();

    expect(changes, [
      {
        'version': 1,
        'permissions': {
          'membersCanInvite': false,
          'membersCanManageMembers': false,
          'membersCanEditAllEntries': false,
        },
      },
    ]);
    // Stays as chosen, although the pull after it brought nothing.
    final tile = find.widgetWithText(SwitchListTile, 'Leute einladen');
    expect(tester.widget<SwitchListTile>(tile).value, isFalse);
  });

  testWidgets('a refused change to the rights goes back', (tester) async {
    await seed();
    answer = (_) => jsonResponse({'code': 'internal'}, status: 500);
    await pumpGroup(tester);
    await openSettings(tester, 'Rechte');

    await tester.tap(find.text('Leute einladen'));
    await tester.pumpAndSettle();

    final tile = find.widgetWithText(SwitchListTile, 'Leute einladen');
    expect(tester.widget<SwitchListTile>(tile).value, isTrue);
    expect(tester.widget<SwitchListTile>(tile).onChanged, isNotNull);
    expect(find.byType(SnackBar), findsOne);
  });

  testWidgets('owners rename the group on its own page', (tester) async {
    await seed();
    Object? sent;
    answer = (options) {
      if (options.method == 'PATCH') sent = options.data;
      return jsonResponse({...groupJson(name: 'Rom 2028'), 'version': 2});
    };
    await pumpGroup(tester);
    await openSettings(tester, 'Allgemein');

    await tester.enterText(find.byType(TextFormField).first, 'Rom 2028 ');
    await tester.tap(find.text('Speichern'));
    await tester.pumpAndSettle();

    expect(sent, {'version': 1, 'name': 'Rom 2028'});
    expect(find.text('Gespeichert'), findsOne);
    // Back on the settings.
    expect(find.text('Gruppe löschen'), findsOne);
  });

  testWidgets('statistics add up the group, or one member', (tester) async {
    await seed();
    await pumpGroup(tester);
    // The tab bar scrolls on narrow phones.
    await tester.ensureVisible(find.text('Statistik'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Statistik'));
    await tester.pumpAndSettle();

    expect(find.text('Ausgaben insgesamt'), findsOneWidget);
    expect(find.text(nb('90,00 €')), findsWidgets);
    expect(find.text('Nach Kategorie'), findsOneWidget);
    expect(find.text('Nach Person'), findsOneWidget);

    Future<void> choose(String current, String member) async {
      await tester.tap(find.text(current));
      await tester.pumpAndSettle();
      await tester.tap(find.text(member).last);
      await tester.pumpAndSettle();
    }

    await choose('Ganze Gruppe', 'Du');
    expect(find.text('Dein Anteil'), findsOneWidget);
    expect(find.text(nb('30,00 €')), findsWidgets);
    expect(find.text(nb('Bezahlt hast du 90,00 €.')), findsOneWidget);
    expect(find.text('Nach Person'), findsNothing);

    // Anyone in the group, placeholders too.
    await choose('Du', 'Carla');
    expect(find.text('Anteil von Carla'), findsOneWidget);
    expect(find.text(nb('30,00 €')), findsWidgets);
    expect(find.text(nb('Bezahlt hat Carla 0,00 €.')), findsOneWidget);

    await choose('Carla', 'Ganze Gruppe');
    expect(find.text('Ausgaben insgesamt'), findsOneWidget);
    expect(find.text('Nach Person'), findsOneWidget);
  });

  testWidgets('an expense shows its receipts and deletes them offline', (
    tester,
  ) async {
    await seed();
    await store.applyPull(
      pullOf(
        pullJson(
          receipts: [
            receiptJson(uuid(30), uuid(10), mediaType: 'application/pdf'),
          ],
        ),
      ),
    );
    await pumpGroup(tester);
    await tester.tap(find.text('Pizza'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Belege'),
      200,
      scrollable: find.byType(Scrollable).last,
    );

    expect(find.text('PDF · 1,2\u00a0kB'), findsOneWidget);
    await tester.tap(find.byTooltip('PDF löschen'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Löschen'));
    await tester.pumpAndSettle();

    expect(find.text('PDF · 1,2\u00a0kB'), findsNothing);
    final [row] = await db.select(db.outbox).get();
    expect(row.type, 'deleteReceipt');
  });
}

/// Remembers the reminders sent; [offline] makes every call fail.
class FakeReminders implements RemindersRepository {
  final List<String> sent = [];
  final List<ReminderResponse> _recent = [];
  bool offline = false;

  @override
  Future<List<ReminderResponse>> list(String groupId) async {
    if (offline) throw _offline();
    return List.of(_recent);
  }

  @override
  Future<List<ReminderResponse>> remind(
    String groupId, {
    String? memberId,
  }) async {
    if (offline) throw _offline();
    final reminder = ReminderResponse(
      (b) => b
        ..memberId = memberId ?? bruno
        ..sentAt = DateTime.now().toUtc(),
    );
    sent.add(reminder.memberId);
    _recent.add(reminder);
    return [reminder];
  }
}

DioException _offline() => DioException(
  requestOptions: RequestOptions(),
  type: DioExceptionType.connectionError,
);
