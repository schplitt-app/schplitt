// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for German (`de`).
class AppLocalizationsDe extends AppLocalizations {
  AppLocalizationsDe([String locale = 'de']) : super(locale);

  @override
  String get appName => 'Schplitt';

  @override
  String get loading => 'Wird geladen …';

  @override
  String get tryAgain => 'Erneut versuchen';

  @override
  String get cancel => 'Abbrechen';

  @override
  String get navGroups => 'Gruppen';

  @override
  String get navAccount => 'Konto';

  @override
  String get serverSetupTitle => 'Mit welchem Server verbinden?';

  @override
  String get serverSetupIntro =>
      'Gib die Adresse des Schplitt-Servers ein, den du oder jemand aus deiner Gruppe betreibt.';

  @override
  String get serverAddress => 'Adresse des Servers';

  @override
  String get serverAddressHint => 'z. B. schplitt.example.org';

  @override
  String get serverAddressInvalid => 'Das ist keine gültige Adresse.';

  @override
  String get serverAddressInsecure => 'Die Adresse muss mit https:// beginnen.';

  @override
  String get serverNotSchplitt =>
      'Unter dieser Adresse läuft kein Schplitt-Server.';

  @override
  String get serverContinue => 'Weiter';

  @override
  String get serverChange => 'Server wechseln';

  @override
  String get signIn => 'Anmelden';

  @override
  String get signOut => 'Abmelden';

  @override
  String get signInIntro =>
      'Teile Ausgaben in der Gruppe und sieh jederzeit, wer wem was schuldet.';

  @override
  String get signInSignedUp =>
      'Dein Konto ist bereit. Melde dich an, um loszulegen.';

  @override
  String signInServer(String host) {
    return 'Server: $host';
  }

  @override
  String get signInFailed =>
      'Anmeldung fehlgeschlagen. Versuche es noch einmal.';

  @override
  String get signInUnavailable =>
      'Der Anmeldedienst ist nicht erreichbar. Versuche es später noch einmal.';

  @override
  String get signInForeign =>
      'Dieser Server schickt dich zur Anmeldung eines anderen Servers. Um dein Konto dort zu schützen, meldet sich die App nicht an.';

  @override
  String get errorOffline => 'Server nicht erreichbar. Prüfe deine Verbindung.';

  @override
  String get errorSignedOut => 'Sitzung abgelaufen. Melde dich neu an.';

  @override
  String get errorForbidden =>
      'Dazu fehlt dir in dieser Gruppe die Berechtigung.';

  @override
  String get errorNotFound =>
      'Nicht gefunden, oder du bist kein Mitglied dieser Gruppe.';

  @override
  String get errorConflict =>
      'Jemand hat das gerade geändert. Lade neu und versuche es erneut.';

  @override
  String get errorInvalid => 'Bitte prüfe deine Eingaben.';

  @override
  String get errorRateLimited => 'Zu viele Anfragen. Warte kurz.';

  @override
  String get errorServer =>
      'Fehler auf dem Server. Versuche es später noch einmal.';

  @override
  String get groupsTitle => 'Deine Gruppen';

  @override
  String get groupsEmpty =>
      'Noch keine Gruppe. Leg eine an oder lass dich einladen.';

  @override
  String groupSettlesIn(String currency) {
    return 'Abrechnung in $currency';
  }

  @override
  String get groupSettled => 'Du bist quitt';

  @override
  String get roleOwner => 'Admin';

  @override
  String get groupCreate => 'Neue Gruppe';

  @override
  String get groupCreateTitle => 'Gruppe anlegen';

  @override
  String get groupCreateDescription =>
      'Du bist Admin der Gruppe und kannst Leute einladen.';

  @override
  String get groupName => 'Name';

  @override
  String get groupNameHint => 'z. B. Rom 2027 oder WG Lindenstraße';

  @override
  String get groupNameInvalid => 'Der Name braucht 1 bis 100 Zeichen.';

  @override
  String get groupBaseCurrency => 'Währung der Gruppe';

  @override
  String get groupBaseCurrencyHint =>
      'In dieser Währung wird abgerechnet. Ausgaben dürfen andere Währungen haben.';

  @override
  String get groupCreateSubmit => 'Gruppe anlegen';

  @override
  String get accountTitle => 'Konto';

  @override
  String get accountEmailNone => 'Keine bestätigte E-Mail-Adresse';

  @override
  String get passkeysHint =>
      'Melde dich mit Fingerabdruck, Gesicht oder der PIN deines Geräts an statt mit einem Passwort.';

  @override
  String get passkeyAdd => 'Passkey hinzufügen';

  @override
  String get passkeyUnnamed => 'Passkey ohne Namen';

  @override
  String passkeySince(String date) {
    return 'Hinzugefügt am $date';
  }

  @override
  String passkeyDelete(String name) {
    return '$name löschen';
  }

  @override
  String get passkeyDeleted =>
      'Passkey gelöscht. Entferne ihn auch in den Passwörtern deines Geräts, sonst schlägt es ihn weiter vor.';

  @override
  String get passkeyKept => 'Es wurde kein Passkey gelöscht.';

  @override
  String get passkeyDeleteFailed =>
      'Der Passkey konnte nicht gelöscht werden. Vielleicht ist dein Browser beim Anmeldedienst mit einem anderen Konto angemeldet. Tippe auf „Im Browser abmelden“ und versuche es noch einmal.';

  @override
  String get passkeyAdded =>
      'Passkey hinzugefügt. Du kannst dich ab jetzt damit anmelden.';

  @override
  String get passkeyCancelled => 'Es wurde kein Passkey hinzugefügt.';

  @override
  String get passkeyOtherAccount =>
      'Der Passkey gehört jetzt zu einem anderen Konto, weil dein Browser beim Anmeldedienst noch damit angemeldet ist. Tippe auf „Im Browser abmelden“ und füge ihn noch einmal hinzu. Löschen kannst du den anderen, wenn du dich mit jenem Konto bei Schplitt anmeldest.';

  @override
  String get passkeyFailed =>
      'Der Passkey konnte nicht hinzugefügt werden. Versuche es noch einmal.';

  @override
  String get accountServer => 'Server';

  @override
  String get profileName => 'Name';

  @override
  String get profileNameHint => 'So sehen dich die anderen.';

  @override
  String get profileCurrency => 'Standardwährung';

  @override
  String get profileCurrencyHint => 'Vorschlag für neue Gruppen.';

  @override
  String get profileCurrencyInvalid => 'Wähle eine Währung aus der Liste.';

  @override
  String get profileSaved => 'Profil gespeichert';

  @override
  String get deviceHint => 'Gilt nur für dieses Gerät.';

  @override
  String get appearance => 'Darstellung';

  @override
  String get themeSystem => 'System';

  @override
  String get themeLight => 'Hell';

  @override
  String get themeDark => 'Dunkel';

  @override
  String get accentTitle => 'Farbe';

  @override
  String get accentJade => 'Jade';

  @override
  String get accentOcean => 'Ozean';

  @override
  String get accentIndigo => 'Indigo';

  @override
  String get accentPlum => 'Pflaume';

  @override
  String get accentRust => 'Rost';

  @override
  String get accentOchre => 'Ocker';

  @override
  String get accentSlate => 'Schiefer';

  @override
  String get language => 'Sprache';

  @override
  String get languageAuto => 'Automatisch (wie das Gerät)';

  @override
  String get languageGerman => 'Deutsch';

  @override
  String get languageEnglish => 'English';

  @override
  String get signOutFailed =>
      'Du bist in der App abgemeldet, beim Anmeldedienst aber noch, bis die Sitzung dort abläuft.';

  @override
  String get syncNow => 'Jetzt synchronisieren';

  @override
  String get syncRunning => 'Wird synchronisiert …';

  @override
  String get syncOffline =>
      'Offline. Änderungen werden übertragen, sobald der Server erreichbar ist.';

  @override
  String get syncFailed =>
      'Synchronisieren fehlgeschlagen. Tippe für einen neuen Versuch.';

  @override
  String syncPending(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Änderungen noch nicht übertragen',
      one: '1 Änderung noch nicht übertragen',
    );
    return '$_temp0';
  }

  @override
  String get syncIssuesTitle => 'Nicht übertragen';

  @override
  String get syncIssueConflict =>
      'Jemand hat das inzwischen geändert. Deine Änderung wurde nicht übernommen.';

  @override
  String get syncIssueReapply => 'Erneut anwenden';

  @override
  String get syncIssueDismiss => 'Verwerfen';

  @override
  String get syncIssueEnterRate => 'Kurs eingeben';

  @override
  String get syncIssueRateTitle => 'Kurs eingeben';

  @override
  String get syncIssueRateHint =>
      'Für diesen Tag hat der Server keinen EZB-Kurs. Mit deinem Kurs wird der Eintrag erneut gesendet.';

  @override
  String get errorExchangeRateRequired =>
      'Für diesen Tag hat der Server keinen EZB-Kurs.';

  @override
  String get syncIssueGone => 'Nicht möglich: Das gibt es nicht mehr.';

  @override
  String syncIssueExpense(String title) {
    return 'Ausgabe „$title“';
  }

  @override
  String get syncIssuePayment => 'Zahlung';

  @override
  String syncIssueCategory(String name) {
    return 'Kategorie „$name“';
  }

  @override
  String syncIssuePlaceholder(String name) {
    return 'Person „$name“';
  }

  @override
  String get syncIssueReceipt => 'Beleg';

  @override
  String get syncIssueMemberRemoval => 'Entfernen einer Person';

  @override
  String get groupSelect => 'Wähle links eine Gruppe aus.';

  @override
  String get entriesEmpty => 'Noch keine Ausgaben oder Zahlungen.';

  @override
  String get entriesNoneMatch => 'Nichts gefunden. Passe die Filter an.';

  @override
  String get entriesSearch => 'Suchen';

  @override
  String get entriesSearchHint => 'Titel oder Notiz';

  @override
  String get entriesSearchClear => 'Suche leeren';

  @override
  String get entriesFilters => 'Filter';

  @override
  String entriesFiltersActive(int count) {
    return '$count aktiv';
  }

  @override
  String get filterMember => 'Person';

  @override
  String get filterMemberAny => 'Alle Personen';

  @override
  String get filterReset => 'Filter zurücksetzen';

  @override
  String get entryPending => 'Noch nicht übertragen';

  @override
  String get memberYou => 'Du';

  @override
  String memberRemoved(String name) {
    return '$name (ausgetreten)';
  }

  @override
  String entryPaidBy(String name) {
    return '$name hat bezahlt';
  }

  @override
  String get entryPaidByYou => 'Du hast bezahlt';

  @override
  String entryPaidByYouAnd(String name) {
    return 'Du und $name habt bezahlt';
  }

  @override
  String entryPaidByTwo(String first, String second) {
    return '$first und $second haben bezahlt';
  }

  @override
  String entryPaidByCount(int count) {
    return '$count Personen haben bezahlt';
  }

  @override
  String entryYouGet(String amount) {
    return 'du bekommst $amount';
  }

  @override
  String entryYourShare(String amount) {
    return 'dein Anteil $amount';
  }

  @override
  String entryYouOwe(String amount) {
    return 'du schuldest $amount';
  }

  @override
  String get entryNotInvolved => 'nicht beteiligt';

  @override
  String get entryPayment => 'Zahlung';

  @override
  String entryOriginalAmount(String amount) {
    return 'bezahlt in $amount';
  }

  @override
  String entryPaymentFromTo(String from, String to) {
    return '$from an $to';
  }

  @override
  String entryPaymentYouTo(String to) {
    return 'Du an $to';
  }

  @override
  String entryPaymentToYou(String from) {
    return '$from an dich';
  }

  @override
  String get categoryNone => 'Ohne Kategorie';

  @override
  String get categoryGroceries => 'Lebensmittel';

  @override
  String get categoryRestaurants => 'Restaurant & Café';

  @override
  String get categoryTransport => 'Verkehr';

  @override
  String get categoryAccommodation => 'Unterkunft';

  @override
  String get categoryActivities => 'Freizeit';

  @override
  String get categoryShopping => 'Einkäufe';

  @override
  String get categoryHousehold => 'Haushalt';

  @override
  String get categoryRent => 'Miete';

  @override
  String get categoryUtilities => 'Nebenkosten';

  @override
  String get categoryHealth => 'Gesundheit';

  @override
  String get categoryGifts => 'Geschenke';

  @override
  String get categoryOther => 'Sonstiges';

  @override
  String get signOutPendingTitle => 'Nicht übertragene Änderungen';

  @override
  String signOutPendingBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count Änderungen sind noch nicht beim Server und gehen beim Abmelden verloren.',
      one: '1 Änderung ist noch nicht beim Server und geht beim Abmelden verloren.',
    );
    return '$_temp0';
  }

  @override
  String get signOutAnyway => 'Trotzdem abmelden';

  @override
  String get accountDeleteTitle => 'Konto löschen';

  @override
  String get accountDeleteBlocked =>
      'Du bist der einzige Admin dieser Gruppen. Mach dort zuerst jemand anderen zum Admin:';

  @override
  String get accountDeletePlaceholders =>
      'In deinen Gruppen bleibst du als Person ohne Konto mit deinem Namen. Ausgaben, Zahlungen und Salden bleiben erhalten.';

  @override
  String accountDeleteGroups(String groups) {
    return 'Gruppen, in denen sonst niemand ein Konto hat, werden gelöscht: $groups.';
  }

  @override
  String get accountDeleteProviderToo =>
      'Dein Anmeldekonto wird ebenfalls gelöscht.';

  @override
  String get accountDeleteProviderStays =>
      'Dein Konto beim Anmeldedienst bleibt bestehen. Lösche es bei Bedarf dort.';

  @override
  String accountDeletePending(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count Änderungen sind noch nicht beim Server und gehen verloren.',
      one: '1 Änderung ist noch nicht beim Server und geht verloren.',
    );
    return '$_temp0';
  }

  @override
  String accountDeleteConfirm(String word) {
    return 'Zum Bestätigen „$word“ eingeben';
  }

  @override
  String get accountDeleteWord => 'LÖSCHEN';

  @override
  String get accountDeleteFinal => 'Konto endgültig löschen';

  @override
  String get accountDeleted => 'Dein Konto ist gelöscht.';

  @override
  String get syncIssueExpenseUnnamed => 'Ausgabe';

  @override
  String get syncIssueCategoryUnnamed => 'Kategorie';

  @override
  String get syncIssueChange => 'Änderung';

  @override
  String get entryAdd => 'Eintragen';

  @override
  String get entryAddLabel => 'Ausgabe oder Zahlung eintragen';

  @override
  String get entryKind => 'Ausgabe oder Zahlung';

  @override
  String get entryKindExpense => 'Ausgabe';

  @override
  String get entryKindPayment => 'Zahlung';

  @override
  String get expenseCreateTitle => 'Ausgabe erfassen';

  @override
  String get expenseEditTitle => 'Ausgabe bearbeiten';

  @override
  String get expenseViewTitle => 'Ausgabe';

  @override
  String get expenseTitle => 'Wofür?';

  @override
  String get expenseTitleHint => 'z. B. Abendessen';

  @override
  String get expenseTitleInvalid => 'Der Titel braucht 1 bis 200 Zeichen.';

  @override
  String get amount => 'Betrag';

  @override
  String get amountInvalid =>
      'Gib einen Betrag über null ein, mit höchstens so vielen Nachkommastellen wie die Währung.';

  @override
  String get currency => 'Währung';

  @override
  String get date => 'Datum';

  @override
  String get category => 'Kategorie';

  @override
  String get payer => 'Bezahlt von';

  @override
  String get payersSeveral => 'Mehrere haben bezahlt';

  @override
  String get payersHint =>
      'Zusammen ergeben die Beträge die Summe. Offene Werte teilen sich den Rest; was du eintippst, wird gesperrt.';

  @override
  String get payersNone => 'Mindestens eine Person muss bezahlt haben.';

  @override
  String get split => 'Aufteilen';

  @override
  String get splitEqual => 'Gleich';

  @override
  String get splitShares => 'Anteile';

  @override
  String get splitPercent => 'Prozent';

  @override
  String get splitExact => 'Beträge';

  @override
  String get splitEqualHint => 'Alle Ausgewählten zahlen gleich viel.';

  @override
  String get splitSharesHint =>
      'Zum Beispiel 2 für ein Paar, 1 für eine Person.';

  @override
  String get splitPercentHint =>
      'Zusammen 100 %. Offene Werte teilen sich den Rest; was du eintippst, wird gesperrt.';

  @override
  String get splitExactHint =>
      'Zusammen der ganze Betrag. Offene Werte teilen sich den Rest; was du eintippst, wird gesperrt.';

  @override
  String splitValueShares(String name) {
    return 'Anteile von $name';
  }

  @override
  String splitValuePercent(String name) {
    return 'Prozent von $name';
  }

  @override
  String splitValueExact(String name) {
    return 'Betrag von $name';
  }

  @override
  String splitPercentOpen(String percent) {
    return 'Noch $percent % offen.';
  }

  @override
  String splitPercentOver(String percent) {
    return '$percent % zu viel.';
  }

  @override
  String splitExactOpen(String amount) {
    return 'Noch $amount offen.';
  }

  @override
  String splitExactOver(String amount) {
    return '$amount zu viel.';
  }

  @override
  String get splitNoParticipants =>
      'Mindestens eine Person muss beteiligt sein.';

  @override
  String splitInvalidValue(String names) {
    return 'Prüfe die Werte bei: $names.';
  }

  @override
  String splitLock(String name) {
    return 'Wert von $name sperren';
  }

  @override
  String splitUnlock(String name) {
    return 'Wert von $name freigeben';
  }

  @override
  String splitZeroValue(String names) {
    return 'Für $names bleibt nichts übrig. Gib einen Wert frei oder nimm das Häkchen weg.';
  }

  @override
  String get note => 'Notiz (optional)';

  @override
  String get noteTooLong => 'Die Notiz darf höchstens 2000 Zeichen haben.';

  @override
  String get rateLoading => 'Kurs wird geladen …';

  @override
  String rateEcb(String date, String from, String rate, String to) {
    return 'EZB-Kurs vom $date: 1 $from = $rate $to';
  }

  @override
  String rateStored(String from, String rate, String to) {
    return 'Gespeicherter EZB-Kurs: 1 $from = $rate $to';
  }

  @override
  String rateEstimate(String date, String from, String rate, String to) {
    return 'Offline geschätzt mit dem EZB-Kurs vom $date: 1 $from = $rate $to. Beim Übertragen setzt der Server den Tageskurs ein.';
  }

  @override
  String rateConverted(String amount) {
    return 'Das sind $amount.';
  }

  @override
  String rateConvertedEstimate(String amount) {
    return 'Das sind etwa $amount.';
  }

  @override
  String get rateUnavailable =>
      'Für diesen Tag hat der Server keinen EZB-Kurs. Gib ihn selbst ein.';

  @override
  String get rateFailed =>
      'Offline lässt sich der EZB-Kurs nicht laden. Gib ihn selbst ein.';

  @override
  String get rateManual => 'Eigenen Kurs verwenden';

  @override
  String rateLabel(String from, String to) {
    return 'Kurs: 1 $from in $to';
  }

  @override
  String get rateInvalid =>
      'Gib eine Zahl über null ein, mit höchstens 10 Nachkommastellen.';

  @override
  String get save => 'Speichern';

  @override
  String get delete => 'Löschen';

  @override
  String get deleteConfirmTitle => 'Wirklich löschen?';

  @override
  String expenseDeleteConfirm(String title) {
    return '„$title“ wird für alle in der Gruppe gelöscht.';
  }

  @override
  String get paymentDeleteConfirm =>
      'Die Zahlung wird für alle in der Gruppe gelöscht.';

  @override
  String entryCreatedBy(String name) {
    return 'Erfasst von $name';
  }

  @override
  String get paymentCreateTitle => 'Zahlung erfassen';

  @override
  String get paymentEditTitle => 'Zahlung bearbeiten';

  @override
  String get paymentViewTitle => 'Zahlung';

  @override
  String get paymentDescription =>
      'Geld, das eine Person einer anderen gegeben hat, etwa zum Ausgleich.';

  @override
  String get paymentFrom => 'Wer hat gezahlt?';

  @override
  String get paymentTo => 'An wen?';

  @override
  String get paymentSameMember => 'Wähle zwei verschiedene Personen.';

  @override
  String get expenseReadOnly =>
      'Nur Admins und wer die Ausgabe erfasst oder bezahlt hat, dürfen sie ändern.';

  @override
  String get paymentReadOnly =>
      'Nur Admins und wer die Zahlung erfasst, gezahlt oder bekommen hat, dürfen sie ändern.';

  @override
  String entryEstimated(String amount) {
    return '≈ $amount';
  }

  @override
  String get entryEstimatedHint =>
      'Geschätzt. Der Server setzt den Kurs beim Übertragen.';

  @override
  String get entryGone => 'Diesen Eintrag gibt es nicht mehr.';

  @override
  String get entrySaveFailed =>
      'Speichern fehlgeschlagen. Versuche es noch einmal.';

  @override
  String get rateMissing =>
      'Der Kurs fehlt noch. Warte kurz oder gib ihn selbst ein.';

  @override
  String get tabEntries => 'Ausgaben';

  @override
  String get tabBalances => 'Salden';

  @override
  String get tabMembers => 'Mitglieder';

  @override
  String get groupSettings => 'Gruppeneinstellungen';

  @override
  String myBalanceGets(String amount) {
    return 'Du bekommst $amount';
  }

  @override
  String myBalanceOwes(String amount) {
    return 'Du schuldest $amount';
  }

  @override
  String get myBalanceSettled => 'Du bist quitt.';

  @override
  String get balancesShow => 'Abrechnen';

  @override
  String get balancesTitle => 'Salden';

  @override
  String get balanceGets => 'bekommt';

  @override
  String get balanceOwes => 'schuldet';

  @override
  String get balanceSettled => 'quitt';

  @override
  String get balancesEstimated =>
      'Enthält offline geschätzte Beträge. Sie werden genau, sobald alles übertragen ist.';

  @override
  String get transfersTitle => 'So wird abgerechnet';

  @override
  String get transfersHint =>
      'Mit diesen Zahlungen sind alle quitt. Erfasse jede Zahlung, sobald sie erledigt ist.';

  @override
  String get transfersNone => 'Alle sind quitt.';

  @override
  String get transferRecord => 'Als bezahlt erfassen';

  @override
  String transferRecordLabel(String from, String to, String amount) {
    return 'Zahlung von $from an $to über $amount erfassen';
  }

  @override
  String get transferRecordDescription =>
      'Betrag und Personen sind vorausgefüllt. Passe sie an, falls anders bezahlt wurde.';

  @override
  String get memberOwner => 'Admin';

  @override
  String get memberPlaceholder => 'ohne Konto';

  @override
  String get membersPlaceholderHint =>
      'Personen ohne Konto sind nur ein Name. Lädst du sie später persönlich ein, übernehmen sie ihre Ausgaben und ihren Saldo.';

  @override
  String memberActions(String name) {
    return 'Aktionen für $name';
  }

  @override
  String get memberRename => 'Umbenennen';

  @override
  String get memberMakeOwner => 'Zum Admin machen';

  @override
  String get memberMakeMember => 'Admin-Rechte entziehen';

  @override
  String get memberStepDown => 'Admin-Rechte abgeben';

  @override
  String get memberRemove => 'Entfernen';

  @override
  String memberRemoveTitle(String name) {
    return '$name entfernen?';
  }

  @override
  String memberRemoveQuestion(String name) {
    return '$name sieht die Gruppe dann nicht mehr. Ausgaben, Zahlungen und Saldo bleiben erhalten.';
  }

  @override
  String get placeholderAdd => 'Person ohne Konto';

  @override
  String get placeholderAddTitle => 'Person ohne Konto hinzufügen';

  @override
  String get placeholderAddDescription => 'Für alle ohne Konto.';

  @override
  String get placeholderAddSubmit => 'Hinzufügen';

  @override
  String get placeholderRenameTitle => 'Umbenennen';

  @override
  String get memberNameInvalid => 'Der Name braucht 1 bis 100 Zeichen.';

  @override
  String get settingsReadOnly => 'Nur Admins ändern diese Einstellungen.';

  @override
  String get settingsCurrencyHint =>
      'Nur änderbar, solange es keine Ausgaben oder Zahlungen gibt.';

  @override
  String get settingsPermissions => 'Was Mitglieder dürfen';

  @override
  String get settingsPermissionsHint => 'Admins dürfen immer alles.';

  @override
  String get permissionInvite => 'Leute einladen';

  @override
  String get permissionInviteHint =>
      'Einladungslinks erstellen. Ausgeschaltet werden die Links der Mitglieder ungültig.';

  @override
  String get permissionManageMembers => 'Mitglieder verwalten';

  @override
  String get permissionManageMembersHint =>
      'Personen ohne Konto hinzufügen, umbenennen und entfernen; Mitglieder ohne Admin-Rechte entfernen.';

  @override
  String get permissionEditAll => 'Alle Einträge bearbeiten';

  @override
  String get permissionEditAllHint =>
      'Sonst nur, was sie selbst erfasst oder bezahlt haben.';

  @override
  String get settingsSaved => 'Gespeichert';

  @override
  String get settingsOnline =>
      'Änderungen an Gruppe und Mitgliedern brauchen eine Verbindung zum Server.';

  @override
  String get leaveHint =>
      'Deine Ausgaben, Zahlungen und dein Saldo bleiben. Mit einer neuen Einladung kommst du zurück.';

  @override
  String get leaveSubmit => 'Gruppe verlassen';

  @override
  String leaveConfirmTitle(String group) {
    return '„$group“ verlassen?';
  }

  @override
  String get leaveConfirmQuestion =>
      'Du siehst die Gruppe dann nicht mehr. Ein offener Saldo bleibt.';

  @override
  String get groupDeleteHint =>
      'Löscht die Gruppe mit allen Ausgaben, Zahlungen und Belegen, für alle Mitglieder.';

  @override
  String get groupDeleteSubmit => 'Gruppe löschen';

  @override
  String groupDeleteConfirmTitle(String group) {
    return '„$group“ löschen?';
  }

  @override
  String get groupDeleteConfirmQuestion =>
      'Alle Mitglieder verlieren die Gruppe mit allen Einträgen. Das lässt sich nicht rückgängig machen.';

  @override
  String get errorLastOwner =>
      'Die Gruppe braucht einen Admin. Mach zuerst jemand anderen zum Admin oder lösche die Gruppe.';

  @override
  String get errorBaseCurrencyLocked =>
      'Die Währung ist fest, weil die Gruppe schon Ausgaben oder Zahlungen hat.';

  @override
  String get errorGroupFull =>
      'Die Gruppe ist voll. Mehr Mitglieder lässt dieser Server nicht zu.';

  @override
  String get errorTooManyGroups =>
      'Du bist schon in so vielen Gruppen, wie dieser Server erlaubt. Verlass eine Gruppe, bevor du eine neue anlegst oder einer beitrittst.';

  @override
  String get errorTooManyInvites =>
      'Die Gruppe hat schon 50 offene Einladungslinks. Widerrufe zuerst einen.';

  @override
  String get errorTooManyAiClients =>
      'Du hast schon so viele KI-Apps und Schlüssel, wie dieser Server erlaubt. Entferne zuerst eine App oder widerrufe einen Schlüssel.';

  @override
  String get errorUnsentChanges =>
      'Deine Änderungen in dieser Gruppe sind noch nicht übertragen. Warte darauf oder verwirf sie.';

  @override
  String get inviteCreate => 'Einladen';

  @override
  String get inviteTitle => 'Leute einladen';

  @override
  String get inviteDescription =>
      'Mit dem Link kann jeder der Gruppe beitreten, solange er gilt.';

  @override
  String invitePersonalTitle(String name) {
    return '$name einladen';
  }

  @override
  String invitePersonalDescription(String name) {
    return 'Wer den Link öffnet, wird zu $name und übernimmt Ausgaben und Saldo. Er gilt einmal.';
  }

  @override
  String get inviteLifetime => 'Gültig für';

  @override
  String inviteHours(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Stunden',
      one: '1 Stunde',
    );
    return '$_temp0';
  }

  @override
  String inviteDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Tage',
      one: '1 Tag',
    );
    return '$_temp0';
  }

  @override
  String get inviteMaxUses => 'Wie oft nutzbar';

  @override
  String get inviteUsesAny => 'Beliebig oft';

  @override
  String inviteUsesLimit(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Höchstens $count-mal',
      one: 'Einmal',
    );
    return '$_temp0';
  }

  @override
  String get inviteCreateSubmit => 'Link erstellen';

  @override
  String get inviteLink => 'Einladungslink';

  @override
  String inviteLinkHint(String date) {
    return 'Gültig bis $date. Der Link erscheint nur jetzt: Kopiere oder teile ihn gleich.';
  }

  @override
  String get inviteCopy => 'Link kopieren';

  @override
  String get inviteCopied => 'Link kopiert';

  @override
  String get inviteShare => 'Teilen';

  @override
  String inviteShareText(String group, String link) {
    return 'Komm in die Gruppe „$group“ bei Schplitt: $link';
  }

  @override
  String get inviteQrLabel => 'QR-Code mit dem Einladungslink';

  @override
  String get inviteQrHint => 'Oder mit der Kamera scannen.';

  @override
  String get invitesTitle => 'Offene Einladungen';

  @override
  String get invitesNone => 'Keine offenen Einladungen.';

  @override
  String get inviteGeneral => 'Einladungslink';

  @override
  String invitePersonalFor(String name) {
    return 'Persönlich für $name';
  }

  @override
  String inviteCreatedBy(String name) {
    return 'Von $name';
  }

  @override
  String inviteUntil(String date) {
    return 'bis $date';
  }

  @override
  String inviteUses(int uses) {
    return '$uses-mal genutzt';
  }

  @override
  String inviteUsesOf(int uses, int max) {
    return '$uses von $max genutzt';
  }

  @override
  String get inviteRevoke => 'Widerrufen';

  @override
  String get inviteRevoked => 'Einladung widerrufen';

  @override
  String get memberInvitePersonal => 'Persönlich einladen';

  @override
  String get invitePageTitle => 'Einladung';

  @override
  String inviteFrom(String name) {
    return '$name lädt dich ein in';
  }

  @override
  String inviteMemberCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Mitglieder',
      one: '1 Mitglied',
    );
    return '$_temp0';
  }

  @override
  String inviteValidUntil(String date) {
    return 'gültig bis $date';
  }

  @override
  String inviteAsPlaceholder(String name) {
    return 'Du trittst als $name bei und übernimmst Ausgaben und Saldo unter diesem Namen.';
  }

  @override
  String get inviteJoin => 'Beitreten';

  @override
  String get inviteSignIn => 'Anmelden und beitreten';

  @override
  String get inviteSignInHint =>
      'Melde dich an, um beizutreten. Ohne Konto legst du bei der Anmeldung eins an.';

  @override
  String inviteServer(String host) {
    return 'Diese Einladung gehört zum Server $host.';
  }

  @override
  String inviteConnectedTo(String host) {
    return 'Die App ist gerade mit $host verbunden.';
  }

  @override
  String inviteConnect(String host) {
    return 'Mit $host verbinden und anmelden';
  }

  @override
  String inviteSignOutFirst(String host) {
    return 'Melde dich unter „Konto“ ab und verbinde die App mit $host, um beizutreten.';
  }

  @override
  String get inviteInvalidTitle => 'Dieser Link funktioniert nicht';

  @override
  String get inviteInvalid =>
      'Die Einladung ist abgelaufen, aufgebraucht oder widerrufen. Bitte um einen neuen Link.';

  @override
  String get inviteMissing =>
      'Öffne den Einladungslink noch einmal vollständig.';

  @override
  String get inviteRefusedTitle => 'Du kannst diese Einladung nicht annehmen';

  @override
  String get inviteAlreadyMember =>
      'Du bist oder warst schon Mitglied dieser Gruppe. Eine persönliche Einladung geht dann nicht.';

  @override
  String get inviteJoinedLater =>
      'Beigetreten. Die Gruppe erscheint nach dem nächsten Abgleich.';

  @override
  String get inviteToGroups => 'Zu deinen Gruppen';

  @override
  String get inviteJoinWithLink => 'Mit Link beitreten';

  @override
  String get invitePasteHint => 'Füge den Einladungslink ein.';

  @override
  String get invitePasteInvalid => 'Das ist kein vollständiger Einladungslink.';

  @override
  String get inviteOpen => 'Öffnen';

  @override
  String get inviteOtherServerTitle => 'Einladung für einen anderen Server';

  @override
  String get receiptsTitle => 'Belege';

  @override
  String receiptsHint(String size) {
    return 'Fotos oder PDFs bis $size. Fotos werden verkleinert, Aufnahmeort und andere Metadaten entfernt.';
  }

  @override
  String receiptsLimit(int count) {
    return 'Eine Ausgabe hat höchstens $count Belege.';
  }

  @override
  String get receiptAdd => 'Beleg anhängen';

  @override
  String get receiptCamera => 'Foto aufnehmen';

  @override
  String get receiptGallery => 'Aus der Galerie';

  @override
  String get receiptFile => 'PDF oder andere Datei';

  @override
  String get receiptPhoto => 'Foto';

  @override
  String get receiptPdf => 'PDF';

  @override
  String get receiptPreparing => 'wird vorbereitet …';

  @override
  String get receiptWithExpense => 'wird mit der Ausgabe gespeichert';

  @override
  String get receiptWaiting => 'wartet auf das Hochladen';

  @override
  String receiptRemove(String name) {
    return '$name entfernen';
  }

  @override
  String receiptDelete(String name) {
    return '$name löschen';
  }

  @override
  String get receiptDeleteTitle => 'Beleg löschen?';

  @override
  String get receiptDeleteConfirm =>
      'Alle in der Gruppe sehen den Beleg dann nicht mehr.';

  @override
  String receiptTooLarge(String size) {
    return 'Die Datei ist größer als $size.';
  }

  @override
  String get receiptNotAReceipt => 'Das ist kein Foto und kein PDF.';

  @override
  String get receiptRefusedTooLarge => 'Die Datei ist zu groß für den Server.';

  @override
  String get receiptRefusedTooMany =>
      'Mehr Belege gehen für diese Ausgabe nicht.';

  @override
  String get receiptRefused => 'Der Server hat den Beleg nicht angenommen.';

  @override
  String get receiptFileMissing => 'Die Datei ist nicht mehr auf dem Gerät.';

  @override
  String get receiptOpenFailed => 'Der Beleg lässt sich nicht öffnen.';

  @override
  String get receiptNoViewer => 'Keine App zum Anzeigen von PDFs gefunden.';

  @override
  String get receiptViewTitle => 'Beleg';

  @override
  String receiptOpen(String name) {
    return '$name öffnen';
  }

  @override
  String get tabStatistics => 'Statistik';

  @override
  String get statsScope => 'Wessen Ausgaben';

  @override
  String get statsScopeGroup => 'Ganze Gruppe';

  @override
  String get filterPeriod => 'Zeitraum';

  @override
  String get periodAll => 'Gesamter Zeitraum';

  @override
  String get periodThisMonth => 'Dieser Monat';

  @override
  String get periodLastMonth => 'Letzter Monat';

  @override
  String get periodThisYear => 'Dieses Jahr';

  @override
  String get periodLastYear => 'Letztes Jahr';

  @override
  String get periodLast12Months => 'Letzte 12 Monate';

  @override
  String get periodCustom => 'Eigener Zeitraum …';

  @override
  String periodRange(String from, String to) {
    return '$from – $to';
  }

  @override
  String get filterCategory => 'Kategorie';

  @override
  String get filterCategoryAny => 'Alle Kategorien';

  @override
  String get statsTotalGroup => 'Ausgaben insgesamt';

  @override
  String get statsTotalMe => 'Dein Anteil';

  @override
  String statsTotalMember(String name) {
    return 'Anteil von $name';
  }

  @override
  String statsPaidMe(String amount) {
    return 'Bezahlt hast du $amount.';
  }

  @override
  String statsPaidMember(String name, String amount) {
    return 'Bezahlt hat $name $amount.';
  }

  @override
  String get statsEmpty =>
      'Noch keine Ausgaben. Sobald es welche gibt, siehst du hier, wohin das Geld geht.';

  @override
  String get statsNoneMatch =>
      'Keine Ausgaben dafür. Wähle einen anderen Zeitraum oder eine andere Kategorie.';

  @override
  String get statsCategoriesTitle => 'Nach Kategorie';

  @override
  String get statsMonthsTitle => 'Nach Monat';

  @override
  String get statsMembersTitle => 'Nach Person';

  @override
  String get statsMembersHint =>
      'Was jede Person bezahlt hat und wie groß ihr Anteil ist.';

  @override
  String get statsPaid => 'bezahlt';

  @override
  String get statsShare => 'Anteil';

  @override
  String statsMonthAmount(String month, String amount) {
    return '$month: $amount';
  }

  @override
  String get receiptUnreadable => 'Die Datei lässt sich nicht lesen.';

  @override
  String get pushChannelName => 'Gruppenaktivität';

  @override
  String get pushSummaryOne => '1 Neuigkeit';

  @override
  String pushSummaryOther(String count) {
    return '$count Neuigkeiten';
  }

  @override
  String get pushSomeone => 'Jemand';

  @override
  String pushExpenseCreatedBy(String name, String title, String amount) {
    return '$name hat „$title“ eingetragen: $amount';
  }

  @override
  String pushExpenseCreated(String title, String amount) {
    return 'Neue Ausgabe „$title“: $amount';
  }

  @override
  String pushExpenseChanged(String title, String amount) {
    return 'Ausgabe „$title“ geändert: $amount';
  }

  @override
  String pushExpenseDeleted(String title, String amount) {
    return 'Ausgabe „$title“ gelöscht: $amount';
  }

  @override
  String pushPaymentCreated(String from, String to, String amount) {
    return 'Neue Zahlung von $from an $to: $amount';
  }

  @override
  String pushPaymentChanged(String from, String to, String amount) {
    return 'Zahlung von $from an $to geändert: $amount';
  }

  @override
  String pushPaymentDeleted(String from, String to, String amount) {
    return 'Zahlung von $from an $to gelöscht: $amount';
  }

  @override
  String pushPaymentCreatedToYou(String from, String amount) {
    return 'Neue Zahlung von $from an dich: $amount';
  }

  @override
  String pushPaymentChangedToYou(String from, String amount) {
    return 'Zahlung von $from an dich geändert: $amount';
  }

  @override
  String pushPaymentDeletedToYou(String from, String amount) {
    return 'Zahlung von $from an dich gelöscht: $amount';
  }

  @override
  String pushPaymentCreatedFromYou(String to, String amount) {
    return 'Neue Zahlung von dir an $to: $amount';
  }

  @override
  String pushPaymentChangedFromYou(String to, String amount) {
    return 'Zahlung von dir an $to geändert: $amount';
  }

  @override
  String pushPaymentDeletedFromYou(String to, String amount) {
    return 'Zahlung von dir an $to gelöscht: $amount';
  }

  @override
  String get pushExpenseCreatedUnknown => 'Neue Ausgabe';

  @override
  String get pushExpenseChangedUnknown => 'Eine Ausgabe wurde geändert';

  @override
  String get pushExpenseDeletedUnknown => 'Eine Ausgabe wurde gelöscht';

  @override
  String get pushPaymentCreatedUnknown => 'Neue Zahlung';

  @override
  String get pushPaymentChangedUnknown => 'Eine Zahlung wurde geändert';

  @override
  String get pushPaymentDeletedUnknown => 'Eine Zahlung wurde gelöscht';

  @override
  String pushMemberJoined(String name) {
    return '$name ist der Gruppe beigetreten';
  }

  @override
  String pushReminder(String name) {
    return '$name bittet dich um Ausgleich';
  }

  @override
  String pushReminderOwes(String name, String payments) {
    return '$name bittet dich um Ausgleich: $payments';
  }

  @override
  String pushReminderPayment(String amount, String to) {
    return '$amount an $to';
  }

  @override
  String get notificationsTitle => 'Benachrichtigungen';

  @override
  String get notificationsHint =>
      'Gilt für dieses Gerät. Du wirst nur über das informiert, was dich betrifft, nie über deine eigenen Änderungen.';

  @override
  String get notifyAll => 'Alle Benachrichtigungen';

  @override
  String get notifyNewExpenses => 'Neue Ausgaben';

  @override
  String get notifyChangedExpenses => 'Geänderte oder gelöschte Ausgaben';

  @override
  String get notifyPayments => 'Zahlungen';

  @override
  String get notifyNewMembers => 'Neue Mitglieder';

  @override
  String get notifyPaymentReminders => 'Zahlungserinnerungen';

  @override
  String get notificationsUnavailableBuild =>
      'Diese Version der App empfängt keine Benachrichtigungen.';

  @override
  String get notificationsUnavailableServices =>
      'Benachrichtigungen brauchen die Google-Play-Dienste. Die fehlen auf diesem Gerät.';

  @override
  String get notificationsUnavailableDistributor =>
      'Benachrichtigungen brauchen eine Zustell-App wie ntfy. Installiere eine und komm zurück.';

  @override
  String get notificationsFindService => 'App finden';

  @override
  String get googlePushTitle => 'Benachrichtigungen über Google?';

  @override
  String get googlePushBody =>
      'Auf diesem Gerät ist keine Zustell-App wie ntfy installiert. Schplitt kann Benachrichtigungen stattdessen über die Google-Dienste des Geräts empfangen.\n\nGoogle erfährt dann, dass und wann eine Nachricht kommt, aber nicht, was darin steht. Du kannst das jederzeit unter „Konto“ ändern.';

  @override
  String get googlePushBodyInstead =>
      'Schplitt empfängt Benachrichtigungen dann über die Google-Dienste des Geräts statt über eine Zustell-App wie ntfy.\n\nGoogle erfährt dann, dass und wann eine Nachricht kommt, aber nicht, was darin steht. Du kannst das jederzeit unter „Konto“ ändern.';

  @override
  String get googlePushDecline => 'Nicht jetzt';

  @override
  String get googlePushUse => 'Google-Dienste nutzen';

  @override
  String get notificationsGoogleOffer =>
      'Oder empfange sie über die Google-Dienste dieses Geräts.';

  @override
  String get notificationsGoogleUse => 'Nutzen';

  @override
  String get notificationsGoogleName => 'Google-Dienste';

  @override
  String get notificationsGoogleStop => 'Nicht mehr nutzen';

  @override
  String get notificationsService => 'Zugestellt von';

  @override
  String get notificationsServiceNone => 'Keine Zustell-App gewählt';

  @override
  String get notificationsServiceTitle => 'Benachrichtigungen zustellen über';

  @override
  String get notificationsServiceChoose => 'Auswählen';

  @override
  String get notificationsServiceChange => 'Ändern';

  @override
  String get notificationsServerOff =>
      'Dieser Server sendet keine Benachrichtigungen an diese App.';

  @override
  String get notificationsAsk =>
      'Schplitt darf noch keine Benachrichtigungen zeigen.';

  @override
  String get notificationsBlocked =>
      'Benachrichtigungen für Schplitt sind in den Geräteeinstellungen aus.';

  @override
  String get notificationsAllow => 'Erlauben';

  @override
  String get notificationsOpenSettings => 'Einstellungen öffnen';

  @override
  String get notificationsNotRegistered =>
      'Dieses Gerät ist beim Server noch nicht angemeldet. Das passiert beim nächsten Abgleich.';

  @override
  String get groupMuteTitle => 'Stummschalten';

  @override
  String get groupMuteHint =>
      'Keine Benachrichtigungen aus dieser Gruppe, auf all deinen Geräten. Gilt nur für dich.';

  @override
  String get categoriesTitle => 'Kategorien';

  @override
  String get categoriesHint =>
      'Die üblichen Kategorien hat jede Gruppe. Ergänzt eigene, etwa „Skipass“, und löscht, was ihr nicht braucht.';

  @override
  String get categoriesNone => 'Die Gruppe hat keine Kategorien.';

  @override
  String get categoriesRightsHint =>
      'Eigene Kategorien umbenennen und löschen dürfen Admins und wer sie angelegt hat, übliche löschen und wiederherstellen nur Admins. Alle dürfen es, wenn Mitglieder alle Einträge bearbeiten dürfen.';

  @override
  String get categoryAdd => 'Neue Kategorie';

  @override
  String get categoryAddTitle => 'Kategorie hinzufügen';

  @override
  String get categoryAddSubmit => 'Hinzufügen';

  @override
  String get categoryRenameTitle => 'Kategorie bearbeiten';

  @override
  String get categoryNameInvalid => 'Der Name braucht 1 bis 50 Zeichen.';

  @override
  String get categoryNameTaken =>
      'Die Gruppe hat schon eine Kategorie mit diesem Namen.';

  @override
  String categoryActions(String name) {
    return 'Aktionen für $name';
  }

  @override
  String get categoryRename => 'Bearbeiten';

  @override
  String categoryDeleteTitle(String name) {
    return '„$name“ löschen?';
  }

  @override
  String get categoryDeleteQuestion =>
      'Ihre Ausgaben verlieren die Kategorie. Das lässt sich nicht rückgängig machen.';

  @override
  String get categoryDeleteBuiltInQuestion =>
      'Ihre Ausgaben verlieren die Kategorie. Du kannst sie wiederherstellen, diese Ausgaben bleiben aber ohne Kategorie.';

  @override
  String get categoriesDeletedTitle => 'Gelöschte Kategorien';

  @override
  String get categoryRestore => 'Wiederherstellen';

  @override
  String get categoryIcon => 'Icon';

  @override
  String categoryIconName(String icon) {
    String _temp0 = intl.Intl.selectLogic(icon, {
      'basket': 'Einkaufskorb',
      'restaurant': 'Besteck',
      'bus': 'Bus',
      'bed': 'Bett',
      'ticket': 'Ticket',
      'bag': 'Einkaufstüte',
      'home': 'Haus',
      'key': 'Schlüssel',
      'bolt': 'Blitz',
      'health': 'Gesundheit',
      'gift': 'Geschenk',
      'fuel': 'Tankstelle',
      'car': 'Auto',
      'parking': 'Parken',
      'plane': 'Flugzeug',
      'train': 'Zug',
      'bike': 'Fahrrad',
      'coffee': 'Kaffee',
      'drinks': 'Getränke',
      'ski': 'Ski',
      'beach': 'Strand',
      'sport': 'Sport',
      'music': 'Musik',
      'culture': 'Kultur',
      'pet': 'Haustier',
      'child': 'Kind',
      'education': 'Bildung',
      'phone': 'Handy',
      'wifi': 'Internet',
      'tools': 'Werkzeug',
      'cleaning': 'Putzen',
      'clothes': 'Kleidung',
      'haircut': 'Friseur',
      'pharmacy': 'Apotheke',
      'donation': 'Spende',
      'insurance': 'Versicherung',
      'camera': 'Kamera',
      'game': 'Spiele',
      'film': 'Film',
      'other': 'Etikett',
    });
    return '$_temp0';
  }

  @override
  String categoryRestoreName(String name) {
    return '$name wiederherstellen';
  }

  @override
  String get exportTitle => 'Exportieren';

  @override
  String get exportHint =>
      'Alle Ausgaben und Zahlungen als Tabelle für Excel oder LibreOffice oder als PDF-Bericht mit Salden. Auch offline.';

  @override
  String get exportCsv => 'Tabelle (CSV)';

  @override
  String get exportReport => 'Bericht (PDF)';

  @override
  String get exportFailed => 'Der Export hat nicht geklappt.';

  @override
  String get exportTypeExpense => 'Ausgabe';

  @override
  String get exportRowBalance => 'Saldo';

  @override
  String get exportColumnDate => 'Datum';

  @override
  String get exportColumnType => 'Art';

  @override
  String get exportColumnDescription => 'Beschreibung';

  @override
  String get exportColumnCategory => 'Kategorie';

  @override
  String get exportColumnPaidBy => 'Bezahlt von';

  @override
  String get exportColumnAmount => 'Betrag';

  @override
  String get exportColumnCurrency => 'Währung';

  @override
  String get exportColumnRate => 'Kurs';

  @override
  String exportColumnBaseAmount(String currency) {
    return 'Betrag in $currency';
  }

  @override
  String get exportColumnNote => 'Notiz';

  @override
  String get reportTitle => 'Bericht';

  @override
  String reportCreated(String date) {
    return 'Erstellt am $date';
  }

  @override
  String reportPeriod(String from, String to) {
    return '$from bis $to';
  }

  @override
  String get reportEntries => 'Ausgaben und Zahlungen';

  @override
  String get reportNoEntries => 'Die Gruppe hat noch keine Einträge.';

  @override
  String reportPage(int page, int pages) {
    return 'Seite $page von $pages';
  }

  @override
  String get tabActivity => 'Verlauf';

  @override
  String get activityEmpty =>
      'Noch keine Änderungen. Ab jetzt steht hier, wer was geändert hat.';

  @override
  String get activityLoadMore => 'Ältere laden';

  @override
  String activityBy(String name) {
    return 'von $name';
  }

  @override
  String get activityByYou => 'von dir';

  @override
  String activityVia(String by, String agent) {
    return '$by über $agent';
  }

  @override
  String get activityViaKey => 'einen KI-Schlüssel';

  @override
  String activityQuoted(String text) {
    return '„$text“';
  }

  @override
  String get activityYes => 'ja';

  @override
  String get activityNo => 'nein';

  @override
  String get activityValueNone => 'keine';

  @override
  String get activityRoleMember => 'Mitglied';

  @override
  String activityAmountConverted(String amount, String base) {
    return '$amount ($base)';
  }

  @override
  String activityExpenseSummary(String amount, String payers) {
    return '$amount, bezahlt von $payers';
  }

  @override
  String get activityGroupCreated => 'Gruppe angelegt';

  @override
  String get activityGroupChanged => 'Einstellungen geändert';

  @override
  String activityMemberAdded(String name) {
    return 'Person ohne Konto hinzugefügt: $name';
  }

  @override
  String activityMemberJoined(String name) {
    return 'Beigetreten: $name';
  }

  @override
  String activityMemberClaimed(String placeholder, String name) {
    return '$placeholder übernommen von $name';
  }

  @override
  String activityMemberLeft(String name) {
    return 'Ausgetreten: $name';
  }

  @override
  String activityMemberRemoved(String name) {
    return 'Entfernt: $name';
  }

  @override
  String activityMemberAccountDeleted(String name) {
    return 'Konto gelöscht: $name bleibt als Person ohne Konto';
  }

  @override
  String activityMemberChanged(String name) {
    return 'Mitglied geändert: $name';
  }

  @override
  String activityCategoryCreated(String name) {
    return 'Kategorie angelegt: $name';
  }

  @override
  String activityCategoryChanged(String name) {
    return 'Kategorie umbenannt: $name';
  }

  @override
  String activityCategoryRestored(String name) {
    return 'Kategorie wiederhergestellt: $name';
  }

  @override
  String activityCategoryDeleted(String name) {
    return 'Kategorie gelöscht: $name';
  }

  @override
  String activityExpenseCreated(String title) {
    return 'Ausgabe erfasst: $title';
  }

  @override
  String activityExpenseChanged(String title) {
    return 'Ausgabe geändert: $title';
  }

  @override
  String activityExpenseDeleted(String title) {
    return 'Ausgabe gelöscht: $title';
  }

  @override
  String activityPaymentCreated(String from, String to) {
    return 'Zahlung erfasst: $from an $to';
  }

  @override
  String activityPaymentChanged(String from, String to) {
    return 'Zahlung geändert: $from an $to';
  }

  @override
  String activityPaymentDeleted(String from, String to) {
    return 'Zahlung gelöscht: $from an $to';
  }

  @override
  String get activityFieldName => 'Name';

  @override
  String get activityFieldBaseCurrency => 'Basiswährung';

  @override
  String get activityFieldRole => 'Rolle';

  @override
  String get activityFieldTitle => 'Titel';

  @override
  String get activityFieldCategory => 'Kategorie';

  @override
  String get activityFieldDate => 'Datum';

  @override
  String get activityFieldAmount => 'Betrag';

  @override
  String get activityFieldPayers => 'Bezahlt von';

  @override
  String get activityFieldShares => 'Aufgeteilt auf';

  @override
  String get activityFieldNote => 'Notiz';

  @override
  String get activityFieldFrom => 'Von';

  @override
  String get activityFieldTo => 'An';

  @override
  String get reminderSend => 'Erinnern';

  @override
  String reminderSendLabel(String name, String amount) {
    return '$name an $amount erinnern';
  }

  @override
  String reminderSentMinutesAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Erinnert vor $count Minuten',
      one: 'Erinnert vor 1 Minute',
    );
    return '$_temp0';
  }

  @override
  String reminderSentHoursAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Erinnert vor $count Stunden',
      one: 'Erinnert vor 1 Stunde',
    );
    return '$_temp0';
  }

  @override
  String get reminderAskAll => 'Alle um Ausgleich bitten';

  @override
  String get reminderAskAllHint =>
      'Alle mit Konto, die laut Abrechnung zahlen, bekommen eine Benachrichtigung, höchstens einmal am Tag.';

  @override
  String get reminderAllReminded =>
      'Du hast in den letzten 24 Stunden alle erinnert.';

  @override
  String reminderSent(String names) {
    return 'Erinnerung an $names gesendet.';
  }

  @override
  String get reminderOffline => 'Erinnern geht nur online.';

  @override
  String get errorRemindedRecently =>
      'Du hast diese Person in den letzten 24 Stunden schon erinnert.';

  @override
  String get errorNothingOwed => 'Laut Abrechnung schuldet niemand etwas.';

  @override
  String get errorNotRemindable => 'Diese Person kann nicht erinnert werden.';

  @override
  String get guestNameTitle => 'Dein Name auf diesem Gerät';

  @override
  String get guestNameDescription =>
      'Dein Name in Gruppen auf diesem Gerät. Lädst du eine hoch, gilt dort der Name deines Kontos.';

  @override
  String get guestNameDefault => 'Ich';

  @override
  String get guestModeHint =>
      'Kein Server? Leg Gruppen nur auf diesem Gerät an und lade sie später hoch.';

  @override
  String get guestModeStart => 'Ohne Konto nutzen';

  @override
  String get groupCreateLocalDescription =>
      'Die Gruppe bleibt auf diesem Gerät. Alle anderen trägst du als Personen ohne Konto ein.';

  @override
  String get groupsEmptyGuest =>
      'Noch keine Gruppen auf diesem Gerät. Leg eine an.';

  @override
  String get guestBannerTitle => 'Nicht angemeldet';

  @override
  String get guestBannerHint => 'Du siehst nur Gruppen auf diesem Gerät.';

  @override
  String get localGroupTitle => 'Nur auf diesem Gerät';

  @override
  String get localGroupUploadHint =>
      'Lade die Gruppe hoch, um andere einzuladen und mehrere Geräte zu nutzen.';

  @override
  String get localGroupSignInHint =>
      'Melde dich an, um die Gruppe hochzuladen und andere einzuladen.';

  @override
  String get activityLocal =>
      'Den Verlauf führt der Server. Er beginnt mit dem Hochladen der Gruppe.';

  @override
  String get uploadTitle => 'Gruppen hochladen?';

  @override
  String get uploadDescription =>
      'Diese Gruppen sind nur auf diesem Gerät. Hochgeladene gehören dann deinem Konto, die anderen bleiben hier.';

  @override
  String get uploadLater => 'Später';

  @override
  String get uploadSubmit => 'Hochladen';

  @override
  String uploadDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Gruppen hochgeladen.',
      one: 'Gruppe hochgeladen.',
    );
    return '$_temp0';
  }

  @override
  String uploadFailed(String names, String reason) {
    return 'Nicht hochgeladen: $names. $reason';
  }

  @override
  String get uploadIdTaken =>
      'Der Server kennt die Gruppe schon von einem anderen Konto.';

  @override
  String get guestAccountHint =>
      'Mit einem Konto auf einem Schplitt-Server teilst du Gruppen und nutzt mehrere Geräte. Gruppen auf diesem Gerät bleiben erhalten.';

  @override
  String get guestConnect => 'Mit Server verbinden';

  @override
  String get guestModeContinue => 'Ohne Anmeldung weiter';

  @override
  String get groupSignedOut => 'Melde dich an, um diese Gruppe zu sehen.';

  @override
  String get legalLinks => 'Rechtliches';

  @override
  String get privacyPolicy => 'Datenschutz';

  @override
  String get legalNotice => 'Impressum';

  @override
  String get linkOpenFailed => 'Die Seite lässt sich nicht öffnen.';

  @override
  String get accountPendingTitle => 'Dein Konto wartet auf Freigabe';

  @override
  String get accountPendingText =>
      'Die Person, die diesen Server betreibt, weiß Bescheid und sieht sich dein Konto bald an. Du bekommst eine Mail, sobald es losgehen kann.';

  @override
  String get accountPendingCheck => 'Erneut prüfen';

  @override
  String get errorAccountPending => 'Dein Konto wartet noch auf Freigabe.';

  @override
  String get payeeTitle => 'Zahlungsinfos';

  @override
  String get payeeHint =>
      'Wer dir in einer Gruppe Geld schuldet, sieht diese Angaben neben der vorgeschlagenen Zahlung. Alles ist freiwillig; Schplitt überweist selbst kein Geld.';

  @override
  String get payeeNone => 'Noch nichts hinterlegt';

  @override
  String get payeePaypal => 'PayPal.Me-Name';

  @override
  String get payeePaypalHint => 'Dein Name oder dein eigener paypal.me-Link.';

  @override
  String get payeePaypalInvalid =>
      'Gib deinen PayPal.Me-Namen aus Buchstaben und Ziffern oder deinen paypal.me-Link ein.';

  @override
  String get payeePaypalCheck => 'Link einmal prüfen';

  @override
  String get payeeIban => 'IBAN';

  @override
  String get payeeIbanInvalid =>
      'Diese IBAN stimmt nicht. Prüfe Länge und Ziffern.';

  @override
  String get payeeHolder => 'Kontoinhaber (optional)';

  @override
  String get payeeHolderHint =>
      'Nur nötig, wenn das Konto nicht auf deinen Namen läuft.';

  @override
  String get payeeHolderInvalid => 'Der Kontoinhaber braucht 1 bis 70 Zeichen.';

  @override
  String get payeeHolderWithoutIban => 'Ein Kontoinhaber braucht eine IBAN.';

  @override
  String get payeeWero => 'Wero';

  @override
  String get payeeWeroHint =>
      'Handynummer mit Ländervorwahl (+49 …) oder E-Mail-Adresse, mit der du Wero nutzt.';

  @override
  String get payeeWeroInvalid =>
      'Gib eine Handynummer mit Ländervorwahl (+49 …) oder eine E-Mail-Adresse ein.';

  @override
  String get payeeSaved => 'Zahlungsinfos gespeichert';

  @override
  String get payeePayPaypal => 'Mit PayPal zahlen';

  @override
  String get payeeCopyIban => 'IBAN kopieren';

  @override
  String get payeeCopyWero => 'Wero-Kontakt kopieren';

  @override
  String get payeeCopyAmount => 'Betrag kopieren';

  @override
  String get payeeCopied => 'Kopiert';

  @override
  String payeeHolderLine(String name) {
    return 'Kontoinhaber: $name';
  }

  @override
  String get payeeOffline =>
      'Zahlungsinfos lassen sich nur mit Verbindung laden.';

  @override
  String payeeOf(String name) {
    return 'So möchte $name das Geld bekommen';
  }

  @override
  String get payeeOpenFailed => 'PayPal ließ sich nicht öffnen.';

  @override
  String get aiAppsTitle => 'KI-Apps';

  @override
  String get aiAppsHint =>
      'Claude, Gemini, Le Chat und andere verbinden, zulassen und einschränken';

  @override
  String get aiAppsCopy => 'Adresse kopieren';

  @override
  String get settingsAiAccess => 'Was KI-Apps in der Gruppe dürfen';

  @override
  String get settingsAiAccessHint =>
      'Gilt für alle in der Gruppe, auch über Gemini und Siri; jedes Mitglied kann es für seine KI-Apps weiter einschränken. Einträge anderer ändert eine KI nur, wenn das Mitglied es selbst darf. Kopieren und Abtippen verhindert das nicht.';

  @override
  String get aiAccessNone => 'Nichts';

  @override
  String get aiAccessRead => 'Nur lesen';

  @override
  String get aiAccessAdd => 'Lesen und eintragen';

  @override
  String get aiAccessEditOwn => 'Auch eigene Einträge ändern';

  @override
  String get aiAccessEditAll => 'Auch Einträge anderer ändern';

  @override
  String get aiAppsIntro =>
      'Mit Claude, ChatGPT, Gemini, Le Chat oder anderen KI-Apps nutzt du Schplitt auch per Chat, etwa „Trag 42 € Pizza ein, gezahlt von mir, für alle“ oder „Wer schuldet mir was?“. Die KI liest deine Gruppen und Salden und trägt Ausgaben und Zahlungen ein oder ändert sie, so weit du es hier erlaubst; löschen kann sie nichts.';

  @override
  String get aiAppsAddress => 'Adresse für die KI-App';

  @override
  String get aiAppsCopiedShort => 'Adresse kopiert';

  @override
  String get aiAppsSteps =>
      'Füge die Adresse in der KI-App als eigenen Connector hinzu: bei Claude unter Einstellungen → Connectors, auch hier am Handy; bei ChatGPT im Browser unter Einstellungen → Apps, sobald dort der Entwicklermodus an ist; bei Gemini unter Apps; bei Le Chat im Browser unter Connectors; bei Apps wie Conduit dort, wo sie MCP-Server verwalten. Melde dich dort mit deinem Schplitt-Konto an und stimme zu. Apps, die dein Server kennt, etwa Claude, ChatGPT und Le Chat, sind damit verbunden; andere lässt du danach hier unter „Wartet auf dich“ zu.';

  @override
  String get aiAppsPrivacy =>
      'Was du der KI-App zeigst, geht an ihren Anbieter. Die Verbindung trennst du hier oder in der KI-App.';

  @override
  String get aiAccessTitle => 'Was deine KI-Apps dürfen';

  @override
  String get aiAccessHint =>
      'Gilt für alle deine KI-Apps und Schlüssel, auch über Gemini und Siri. Die Inhaber einer Gruppe können es dort weiter einschränken; Einträge anderer ändert eine KI nie, wenn du es selbst nicht darfst.';

  @override
  String get aiAppsPending => 'Wartet auf dich';

  @override
  String get aiAppsPendingHint =>
      'Diese Apps haben sich mit deinem Konto angemeldet, sehen aber noch nichts. Lass nur zu, was du selbst gerade verbunden hast, und prüfe, wohin die App gehört: den Namen kann sich jede App selbst geben.';

  @override
  String aiAppOrigin(String origin) {
    return 'Gehört zu $origin';
  }

  @override
  String get aiAppOriginUnknown => 'Herkunft unbekannt';

  @override
  String get aiAppApprove => 'Zulassen';

  @override
  String get aiAppReject => 'Ablehnen';

  @override
  String get aiAppsConnected => 'Deine KI-Apps';

  @override
  String get aiAppApproved => 'Zugelassen';

  @override
  String get aiAppRejected => 'Abgelehnt';

  @override
  String get aiAppRemove => 'Entfernen';

  @override
  String get aiKeysTitle => 'Schlüssel für andere KI-Apps';

  @override
  String get aiKeysHint =>
      'Für Apps, die sich nicht selbst anmelden können, etwa eine lokale KI mit Ollama: Trage dort die Adresse oben und den Schlüssel als Bearer-Token ein. Ein Schlüssel öffnet nur den KI-Zugang, nicht dein Konto.';

  @override
  String get aiKeyCreate => 'Schlüssel erstellen';

  @override
  String get aiKeyName => 'Name des Schlüssels';

  @override
  String get aiKeyNameInvalid => 'Gib einen Namen mit 1 bis 100 Zeichen ein.';

  @override
  String get aiKeyDays => 'Gültig (Tage)';

  @override
  String aiKeyDaysInvalid(int max) {
    return 'Ein Schlüssel gilt 1 bis $max Tage.';
  }

  @override
  String aiKeyCreated(String name) {
    return 'Schlüssel „$name“';
  }

  @override
  String get aiKeyOnce =>
      'Kopiere ihn jetzt: Er wird nur dieses eine Mal angezeigt.';

  @override
  String get aiKeyCopy => 'Schlüssel kopieren';

  @override
  String get aiKeyCopied => 'Schlüssel kopiert';

  @override
  String aiKeyExpires(String date) {
    return 'Gilt bis $date';
  }

  @override
  String get aiKeyRevoke => 'Widerrufen';

  @override
  String aiClientsLimit(int used, int max) {
    return 'Zugelassen: $used von $max KI-Apps und Schlüsseln. Wartende und abgelehnte Apps zählen nicht mit.';
  }

  @override
  String get aiAppsNotOffered =>
      'Dieser Server bietet keinen Zugang für KI-Apps.';

  @override
  String get settingsGeneral => 'Allgemein';

  @override
  String get settingsRights => 'Rechte';

  @override
  String get settingsRightsSummary => 'Was Mitglieder und KI-Apps dürfen';

  @override
  String get settingsAtOnce => 'Änderungen gelten sofort.';

  @override
  String get permissionAllowed => 'Erlaubt';

  @override
  String get permissionNotAllowed => 'Nicht erlaubt';

  @override
  String get exportSummary => 'Tabelle (CSV) oder Bericht (PDF)';

  @override
  String get profileTitle => 'Profil';

  @override
  String get themeTitle => 'Design';

  @override
  String get passkeysTitle => 'Passkeys';

  @override
  String get notificationsSummary => 'Worüber dich dieses Gerät informiert';

  @override
  String get notificationsSummaryOff => 'Kommen auf diesem Gerät nicht an';

  @override
  String categoriesSummary(int count) {
    return 'Eigene Kategorien: $count';
  }

  @override
  String aiAppsSummaryPending(int count) {
    return 'Wartet auf dich: $count';
  }

  @override
  String get profileEmail => 'E-Mail';

  @override
  String get profileEmailHint => 'Kommt von deinem Anmeldekonto.';

  @override
  String get aboutTitle => 'Über Schplitt';

  @override
  String get aboutAppVersion => 'App-Version';

  @override
  String get aboutVariant => 'Variante';

  @override
  String get aboutServerVersion => 'Server-Version';

  @override
  String get aboutSystem => 'System';

  @override
  String get aboutDevice => 'Gerät';

  @override
  String get aboutUnknown => 'unbekannt';

  @override
  String get aboutCopy => 'Angaben kopieren';

  @override
  String get aboutCopied => 'Angaben kopiert';

  @override
  String get aboutCopyHint =>
      'Hilft bei einer Fehlermeldung. Enthält keine persönlichen Daten.';

  @override
  String get aboutSource => 'Quellcode';

  @override
  String get aboutLicenseOwn => 'Die App ist freie Software unter der MPL-2.0.';

  @override
  String get aboutLicenses => 'Lizenzen';

  @override
  String get aboutLicensesHint => 'Verwendete Pakete und Schriften';

  @override
  String get securityTitle => 'Sicherheit';

  @override
  String get securitySummary => 'Passwort, Passkeys und mehr';

  @override
  String get securityPassword => 'Passwort';

  @override
  String get securityPasswordHint =>
      'Handy verloren? Ändere dein Passwort und wähle dabei „Von anderen Geräten abmelden“. Danach meldest du dich auch in dieser App neu an.';

  @override
  String get securityPasswordChange => 'Passwort ändern';

  @override
  String get securityPasswordSet => 'Passwort festlegen';

  @override
  String get securityPasswordChanged => 'Dein neues Passwort gilt ab jetzt.';

  @override
  String get securityTotp => 'Zwei-Faktor-App';

  @override
  String get securityTotpHint =>
      'Fragt beim Anmelden mit Passwort zusätzlich nach einem Code aus einer App. Wer sich mit einem Passkey oder über einen Anbieter wie Google anmeldet, braucht keinen.';

  @override
  String get securityTotpAdd => 'App einrichten';

  @override
  String get securityTotpUnnamed => 'App ohne Namen';

  @override
  String get securityTotpAdded =>
      'App eingerichtet. Beim nächsten Anmelden mit Passwort wirst du nach einem Code gefragt.';

  @override
  String get securityTotpDeleted => 'App entfernt.';

  @override
  String get securityEmail => 'E-Mail-Adresse';

  @override
  String get securityEmailHint =>
      'Die neue Adresse gilt erst, wenn du den Link in der Mail geöffnet hast. Bis dahin fragt jede neue Anmeldung nach der Adresse; gib dort die bisherige ein, um nichts zu ändern.';

  @override
  String get securityEmailChange => 'Adresse ändern';

  @override
  String get securityEmailChanged => 'Deine E-Mail-Adresse ist bestätigt.';

  @override
  String get securityCancelled => 'Es wurde nichts geändert.';

  @override
  String get securityFailed =>
      'Das hat nicht geklappt. Versuche es noch einmal.';

  @override
  String get securityAccount => 'Konto beim Anmeldedienst verwalten';

  @override
  String get securityAccountHint =>
      'Passwort, E-Mail-Adresse und alles Weitere zur Anmeldung änderst du beim Anmeldedienst dieses Servers.';

  @override
  String get securityHint =>
      'Zur Sicherheit musst du dich bei jeder Änderung eventuell noch einmal anmelden.';

  @override
  String get securityEmailClosed =>
      'Hast du eine neue Adresse eingegeben? Dann öffne den Link in der Mail dorthin.';

  @override
  String get securityTotpUnknown =>
      'Welche Apps eingerichtet sind, kann Schplitt nicht abrufen.';

  @override
  String get securityBrowserSignOut => 'Im Browser abmelden';

  @override
  String get securityBrowserSignOutHint =>
      'Beendet die Anmeldung mit dem anderen Konto. Deine Daten in der App bleiben.';

  @override
  String get securityOtherAccount =>
      'Die Änderung gilt für ein anderes Konto, weil dein Browser beim Anmeldedienst noch damit angemeldet ist. Tippe auf „Im Browser abmelden“ und versuche es noch einmal.';

  @override
  String get securityLinkedTitle => 'Verknüpfte Konten';

  @override
  String get securityLinkedHint =>
      'Melde dich auch mit einem dieser Konten an. Jedes kann nur zu einem Schplitt-Konto gehören.';

  @override
  String get securityLinked => 'Verknüpft';

  @override
  String get securityLinkedOnly =>
      'Deine einzige Anmeldemöglichkeit. Lege zuerst ein Passwort fest, wenn du sie trennen willst.';

  @override
  String get securityLink => 'Verknüpfen';

  @override
  String get securityLinkDone =>
      'Konto verknüpft. Du kannst dich ab jetzt damit anmelden.';

  @override
  String get securityLinkFailed =>
      'Das Konto konnte nicht verknüpft werden. Vielleicht gehört es schon zu einem anderen Schplitt-Konto.';

  @override
  String get securityUnlink => 'Trennen';

  @override
  String get securityUnlinkDone => 'Konto getrennt.';

  @override
  String securityLinkNamed(String name) {
    return '$name verknüpfen';
  }

  @override
  String securityUnlinkNamed(String name) {
    return '$name trennen';
  }

  @override
  String securityUnlinkTitle(String name) {
    return '$name trennen?';
  }

  @override
  String securityUnlinkQuestion(String name) {
    return 'Du kannst dich dann nicht mehr mit $name anmelden. Zur Sicherheit musst du dich eventuell noch einmal anmelden.';
  }

  @override
  String get securityOtherAccountNothing =>
      'Es wurde nichts geändert, weil dein Browser beim Anmeldedienst mit einem anderen Konto angemeldet ist. Tippe auf „Im Browser abmelden“ und versuche es noch einmal.';

  @override
  String get passkeysUnknown =>
      'Welche Passkeys du hast, kann Schplitt nicht abrufen.';
}
