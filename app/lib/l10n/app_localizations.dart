import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'app_localizations_de.dart';
import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('de'),
    Locale('en'),
  ];

  /// No description provided for @appName.
  ///
  /// In de, this message translates to:
  /// **'Schplitt'**
  String get appName;

  /// No description provided for @loading.
  ///
  /// In de, this message translates to:
  /// **'Wird geladen …'**
  String get loading;

  /// No description provided for @tryAgain.
  ///
  /// In de, this message translates to:
  /// **'Erneut versuchen'**
  String get tryAgain;

  /// No description provided for @cancel.
  ///
  /// In de, this message translates to:
  /// **'Abbrechen'**
  String get cancel;

  /// No description provided for @navGroups.
  ///
  /// In de, this message translates to:
  /// **'Gruppen'**
  String get navGroups;

  /// No description provided for @navAccount.
  ///
  /// In de, this message translates to:
  /// **'Konto'**
  String get navAccount;

  /// No description provided for @serverSetupTitle.
  ///
  /// In de, this message translates to:
  /// **'Mit welchem Server verbinden?'**
  String get serverSetupTitle;

  /// No description provided for @serverSetupIntro.
  ///
  /// In de, this message translates to:
  /// **'Gib die Adresse des Schplitt-Servers ein, den du oder jemand aus deiner Gruppe betreibt.'**
  String get serverSetupIntro;

  /// No description provided for @serverAddress.
  ///
  /// In de, this message translates to:
  /// **'Adresse des Servers'**
  String get serverAddress;

  /// No description provided for @serverAddressHint.
  ///
  /// In de, this message translates to:
  /// **'z. B. schplitt.example.org'**
  String get serverAddressHint;

  /// No description provided for @serverAddressInvalid.
  ///
  /// In de, this message translates to:
  /// **'Das ist keine gültige Adresse.'**
  String get serverAddressInvalid;

  /// No description provided for @serverAddressInsecure.
  ///
  /// In de, this message translates to:
  /// **'Die Adresse muss mit https:// beginnen.'**
  String get serverAddressInsecure;

  /// No description provided for @serverNotSchplitt.
  ///
  /// In de, this message translates to:
  /// **'Unter dieser Adresse läuft kein Schplitt-Server.'**
  String get serverNotSchplitt;

  /// No description provided for @serverContinue.
  ///
  /// In de, this message translates to:
  /// **'Weiter'**
  String get serverContinue;

  /// No description provided for @serverChange.
  ///
  /// In de, this message translates to:
  /// **'Server wechseln'**
  String get serverChange;

  /// No description provided for @signIn.
  ///
  /// In de, this message translates to:
  /// **'Anmelden'**
  String get signIn;

  /// No description provided for @signOut.
  ///
  /// In de, this message translates to:
  /// **'Abmelden'**
  String get signOut;

  /// No description provided for @signInIntro.
  ///
  /// In de, this message translates to:
  /// **'Teile Ausgaben in der Gruppe und sieh jederzeit, wer wem was schuldet.'**
  String get signInIntro;

  /// No description provided for @signInSignedUp.
  ///
  /// In de, this message translates to:
  /// **'Dein Konto ist bereit. Melde dich an, um loszulegen.'**
  String get signInSignedUp;

  /// No description provided for @signInServer.
  ///
  /// In de, this message translates to:
  /// **'Server: {host}'**
  String signInServer(String host);

  /// No description provided for @signInFailed.
  ///
  /// In de, this message translates to:
  /// **'Anmeldung fehlgeschlagen. Versuche es noch einmal.'**
  String get signInFailed;

  /// No description provided for @signInUnavailable.
  ///
  /// In de, this message translates to:
  /// **'Der Anmeldedienst ist nicht erreichbar. Versuche es später noch einmal.'**
  String get signInUnavailable;

  /// No description provided for @signInForeign.
  ///
  /// In de, this message translates to:
  /// **'Dieser Server schickt dich zur Anmeldung eines anderen Servers. Um dein Konto dort zu schützen, meldet sich die App nicht an.'**
  String get signInForeign;

  /// No description provided for @errorOffline.
  ///
  /// In de, this message translates to:
  /// **'Server nicht erreichbar. Prüfe deine Verbindung.'**
  String get errorOffline;

  /// No description provided for @errorSignedOut.
  ///
  /// In de, this message translates to:
  /// **'Sitzung abgelaufen. Melde dich neu an.'**
  String get errorSignedOut;

  /// No description provided for @errorForbidden.
  ///
  /// In de, this message translates to:
  /// **'Dazu fehlt dir in dieser Gruppe die Berechtigung.'**
  String get errorForbidden;

  /// No description provided for @errorNotFound.
  ///
  /// In de, this message translates to:
  /// **'Nicht gefunden, oder du bist kein Mitglied dieser Gruppe.'**
  String get errorNotFound;

  /// No description provided for @errorConflict.
  ///
  /// In de, this message translates to:
  /// **'Jemand hat das gerade geändert. Lade neu und versuche es erneut.'**
  String get errorConflict;

  /// No description provided for @errorInvalid.
  ///
  /// In de, this message translates to:
  /// **'Bitte prüfe deine Eingaben.'**
  String get errorInvalid;

  /// No description provided for @errorRateLimited.
  ///
  /// In de, this message translates to:
  /// **'Zu viele Anfragen. Warte kurz.'**
  String get errorRateLimited;

  /// No description provided for @errorServer.
  ///
  /// In de, this message translates to:
  /// **'Fehler auf dem Server. Versuche es später noch einmal.'**
  String get errorServer;

  /// No description provided for @groupsTitle.
  ///
  /// In de, this message translates to:
  /// **'Deine Gruppen'**
  String get groupsTitle;

  /// No description provided for @groupsEmpty.
  ///
  /// In de, this message translates to:
  /// **'Noch keine Gruppe. Leg eine an oder lass dich einladen.'**
  String get groupsEmpty;

  /// No description provided for @groupSettlesIn.
  ///
  /// In de, this message translates to:
  /// **'Abrechnung in {currency}'**
  String groupSettlesIn(String currency);

  /// No description provided for @groupSettled.
  ///
  /// In de, this message translates to:
  /// **'Du bist quitt'**
  String get groupSettled;

  /// No description provided for @roleOwner.
  ///
  /// In de, this message translates to:
  /// **'Admin'**
  String get roleOwner;

  /// No description provided for @groupCreate.
  ///
  /// In de, this message translates to:
  /// **'Neue Gruppe'**
  String get groupCreate;

  /// No description provided for @groupCreateTitle.
  ///
  /// In de, this message translates to:
  /// **'Gruppe anlegen'**
  String get groupCreateTitle;

  /// No description provided for @groupCreateDescription.
  ///
  /// In de, this message translates to:
  /// **'Du bist Admin der Gruppe und kannst Leute einladen.'**
  String get groupCreateDescription;

  /// No description provided for @groupName.
  ///
  /// In de, this message translates to:
  /// **'Name'**
  String get groupName;

  /// No description provided for @groupNameHint.
  ///
  /// In de, this message translates to:
  /// **'z. B. Rom 2027 oder WG Lindenstraße'**
  String get groupNameHint;

  /// No description provided for @groupNameInvalid.
  ///
  /// In de, this message translates to:
  /// **'Der Name braucht 1 bis 100 Zeichen.'**
  String get groupNameInvalid;

  /// No description provided for @groupBaseCurrency.
  ///
  /// In de, this message translates to:
  /// **'Währung der Gruppe'**
  String get groupBaseCurrency;

  /// No description provided for @groupBaseCurrencyHint.
  ///
  /// In de, this message translates to:
  /// **'In dieser Währung wird abgerechnet. Ausgaben dürfen andere Währungen haben.'**
  String get groupBaseCurrencyHint;

  /// No description provided for @groupCreateSubmit.
  ///
  /// In de, this message translates to:
  /// **'Gruppe anlegen'**
  String get groupCreateSubmit;

  /// No description provided for @accountTitle.
  ///
  /// In de, this message translates to:
  /// **'Konto'**
  String get accountTitle;

  /// No description provided for @accountEmailNone.
  ///
  /// In de, this message translates to:
  /// **'Keine bestätigte E-Mail-Adresse'**
  String get accountEmailNone;

  /// No description provided for @passkeysHint.
  ///
  /// In de, this message translates to:
  /// **'Melde dich mit Fingerabdruck, Gesicht oder der PIN deines Geräts an statt mit einem Passwort.'**
  String get passkeysHint;

  /// No description provided for @passkeyAdd.
  ///
  /// In de, this message translates to:
  /// **'Passkey hinzufügen'**
  String get passkeyAdd;

  /// No description provided for @passkeyUnnamed.
  ///
  /// In de, this message translates to:
  /// **'Passkey ohne Namen'**
  String get passkeyUnnamed;

  /// No description provided for @passkeySince.
  ///
  /// In de, this message translates to:
  /// **'Hinzugefügt am {date}'**
  String passkeySince(String date);

  /// No description provided for @passkeyDelete.
  ///
  /// In de, this message translates to:
  /// **'{name} löschen'**
  String passkeyDelete(String name);

  /// No description provided for @passkeyDeleted.
  ///
  /// In de, this message translates to:
  /// **'Passkey gelöscht. Entferne ihn auch in den Passwörtern deines Geräts, sonst schlägt es ihn weiter vor.'**
  String get passkeyDeleted;

  /// No description provided for @passkeyKept.
  ///
  /// In de, this message translates to:
  /// **'Es wurde kein Passkey gelöscht.'**
  String get passkeyKept;

  /// No description provided for @passkeyDeleteFailed.
  ///
  /// In de, this message translates to:
  /// **'Der Passkey konnte nicht gelöscht werden. Vielleicht ist dein Browser beim Anmeldedienst mit einem anderen Konto angemeldet. Tippe auf „Im Browser abmelden“ und versuche es noch einmal.'**
  String get passkeyDeleteFailed;

  /// No description provided for @passkeyAdded.
  ///
  /// In de, this message translates to:
  /// **'Passkey hinzugefügt. Du kannst dich ab jetzt damit anmelden.'**
  String get passkeyAdded;

  /// No description provided for @passkeyCancelled.
  ///
  /// In de, this message translates to:
  /// **'Es wurde kein Passkey hinzugefügt.'**
  String get passkeyCancelled;

  /// No description provided for @passkeyOtherAccount.
  ///
  /// In de, this message translates to:
  /// **'Der Passkey gehört jetzt zu einem anderen Konto, weil dein Browser beim Anmeldedienst noch damit angemeldet ist. Tippe auf „Im Browser abmelden“ und füge ihn noch einmal hinzu. Löschen kannst du den anderen, wenn du dich mit jenem Konto bei Schplitt anmeldest.'**
  String get passkeyOtherAccount;

  /// No description provided for @passkeyFailed.
  ///
  /// In de, this message translates to:
  /// **'Der Passkey konnte nicht hinzugefügt werden. Versuche es noch einmal.'**
  String get passkeyFailed;

  /// No description provided for @accountServer.
  ///
  /// In de, this message translates to:
  /// **'Server'**
  String get accountServer;

  /// No description provided for @profileName.
  ///
  /// In de, this message translates to:
  /// **'Name'**
  String get profileName;

  /// No description provided for @profileNameHint.
  ///
  /// In de, this message translates to:
  /// **'So sehen dich die anderen.'**
  String get profileNameHint;

  /// No description provided for @profileCurrency.
  ///
  /// In de, this message translates to:
  /// **'Standardwährung'**
  String get profileCurrency;

  /// No description provided for @profileCurrencyHint.
  ///
  /// In de, this message translates to:
  /// **'Vorschlag für neue Gruppen.'**
  String get profileCurrencyHint;

  /// No description provided for @profileCurrencyInvalid.
  ///
  /// In de, this message translates to:
  /// **'Wähle eine Währung aus der Liste.'**
  String get profileCurrencyInvalid;

  /// No description provided for @profileSaved.
  ///
  /// In de, this message translates to:
  /// **'Profil gespeichert'**
  String get profileSaved;

  /// No description provided for @deviceHint.
  ///
  /// In de, this message translates to:
  /// **'Gilt nur für dieses Gerät.'**
  String get deviceHint;

  /// No description provided for @appearance.
  ///
  /// In de, this message translates to:
  /// **'Darstellung'**
  String get appearance;

  /// No description provided for @themeSystem.
  ///
  /// In de, this message translates to:
  /// **'System'**
  String get themeSystem;

  /// No description provided for @themeLight.
  ///
  /// In de, this message translates to:
  /// **'Hell'**
  String get themeLight;

  /// No description provided for @themeDark.
  ///
  /// In de, this message translates to:
  /// **'Dunkel'**
  String get themeDark;

  /// No description provided for @accentTitle.
  ///
  /// In de, this message translates to:
  /// **'Farbe'**
  String get accentTitle;

  /// No description provided for @accentJade.
  ///
  /// In de, this message translates to:
  /// **'Jade'**
  String get accentJade;

  /// No description provided for @accentOcean.
  ///
  /// In de, this message translates to:
  /// **'Ozean'**
  String get accentOcean;

  /// No description provided for @accentIndigo.
  ///
  /// In de, this message translates to:
  /// **'Indigo'**
  String get accentIndigo;

  /// No description provided for @accentPlum.
  ///
  /// In de, this message translates to:
  /// **'Pflaume'**
  String get accentPlum;

  /// No description provided for @accentRust.
  ///
  /// In de, this message translates to:
  /// **'Rost'**
  String get accentRust;

  /// No description provided for @accentOchre.
  ///
  /// In de, this message translates to:
  /// **'Ocker'**
  String get accentOchre;

  /// No description provided for @accentSlate.
  ///
  /// In de, this message translates to:
  /// **'Schiefer'**
  String get accentSlate;

  /// No description provided for @language.
  ///
  /// In de, this message translates to:
  /// **'Sprache'**
  String get language;

  /// No description provided for @languageAuto.
  ///
  /// In de, this message translates to:
  /// **'Automatisch (wie das Gerät)'**
  String get languageAuto;

  /// No description provided for @languageGerman.
  ///
  /// In de, this message translates to:
  /// **'Deutsch'**
  String get languageGerman;

  /// No description provided for @languageEnglish.
  ///
  /// In de, this message translates to:
  /// **'English'**
  String get languageEnglish;

  /// No description provided for @signOutFailed.
  ///
  /// In de, this message translates to:
  /// **'Du bist in der App abgemeldet, beim Anmeldedienst aber noch, bis die Sitzung dort abläuft.'**
  String get signOutFailed;

  /// No description provided for @syncNow.
  ///
  /// In de, this message translates to:
  /// **'Jetzt synchronisieren'**
  String get syncNow;

  /// No description provided for @syncRunning.
  ///
  /// In de, this message translates to:
  /// **'Wird synchronisiert …'**
  String get syncRunning;

  /// No description provided for @syncOffline.
  ///
  /// In de, this message translates to:
  /// **'Offline. Änderungen werden übertragen, sobald der Server erreichbar ist.'**
  String get syncOffline;

  /// No description provided for @syncFailed.
  ///
  /// In de, this message translates to:
  /// **'Synchronisieren fehlgeschlagen. Tippe für einen neuen Versuch.'**
  String get syncFailed;

  /// No description provided for @syncPending.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 Änderung noch nicht übertragen} other{{count} Änderungen noch nicht übertragen}}'**
  String syncPending(int count);

  /// No description provided for @syncIssuesTitle.
  ///
  /// In de, this message translates to:
  /// **'Nicht übertragen'**
  String get syncIssuesTitle;

  /// No description provided for @syncIssueConflict.
  ///
  /// In de, this message translates to:
  /// **'Jemand hat das inzwischen geändert. Deine Änderung wurde nicht übernommen.'**
  String get syncIssueConflict;

  /// No description provided for @syncIssueReapply.
  ///
  /// In de, this message translates to:
  /// **'Erneut anwenden'**
  String get syncIssueReapply;

  /// No description provided for @syncIssueDismiss.
  ///
  /// In de, this message translates to:
  /// **'Verwerfen'**
  String get syncIssueDismiss;

  /// No description provided for @syncIssueEnterRate.
  ///
  /// In de, this message translates to:
  /// **'Kurs eingeben'**
  String get syncIssueEnterRate;

  /// No description provided for @syncIssueRateTitle.
  ///
  /// In de, this message translates to:
  /// **'Kurs eingeben'**
  String get syncIssueRateTitle;

  /// No description provided for @syncIssueRateHint.
  ///
  /// In de, this message translates to:
  /// **'Für diesen Tag hat der Server keinen EZB-Kurs. Mit deinem Kurs wird der Eintrag erneut gesendet.'**
  String get syncIssueRateHint;

  /// No description provided for @errorExchangeRateRequired.
  ///
  /// In de, this message translates to:
  /// **'Für diesen Tag hat der Server keinen EZB-Kurs.'**
  String get errorExchangeRateRequired;

  /// No description provided for @syncIssueGone.
  ///
  /// In de, this message translates to:
  /// **'Nicht möglich: Das gibt es nicht mehr.'**
  String get syncIssueGone;

  /// No description provided for @syncIssueExpense.
  ///
  /// In de, this message translates to:
  /// **'Ausgabe „{title}“'**
  String syncIssueExpense(String title);

  /// No description provided for @syncIssuePayment.
  ///
  /// In de, this message translates to:
  /// **'Zahlung'**
  String get syncIssuePayment;

  /// No description provided for @syncIssueCategory.
  ///
  /// In de, this message translates to:
  /// **'Kategorie „{name}“'**
  String syncIssueCategory(String name);

  /// No description provided for @syncIssuePlaceholder.
  ///
  /// In de, this message translates to:
  /// **'Person „{name}“'**
  String syncIssuePlaceholder(String name);

  /// No description provided for @syncIssueReceipt.
  ///
  /// In de, this message translates to:
  /// **'Beleg'**
  String get syncIssueReceipt;

  /// No description provided for @syncIssueMemberRemoval.
  ///
  /// In de, this message translates to:
  /// **'Entfernen einer Person'**
  String get syncIssueMemberRemoval;

  /// No description provided for @groupSelect.
  ///
  /// In de, this message translates to:
  /// **'Wähle links eine Gruppe aus.'**
  String get groupSelect;

  /// No description provided for @entriesEmpty.
  ///
  /// In de, this message translates to:
  /// **'Noch keine Ausgaben oder Zahlungen.'**
  String get entriesEmpty;

  /// No description provided for @entriesNoneMatch.
  ///
  /// In de, this message translates to:
  /// **'Nichts gefunden. Passe die Filter an.'**
  String get entriesNoneMatch;

  /// No description provided for @entriesSearch.
  ///
  /// In de, this message translates to:
  /// **'Suchen'**
  String get entriesSearch;

  /// No description provided for @entriesSearchHint.
  ///
  /// In de, this message translates to:
  /// **'Titel oder Notiz'**
  String get entriesSearchHint;

  /// No description provided for @entriesSearchClear.
  ///
  /// In de, this message translates to:
  /// **'Suche leeren'**
  String get entriesSearchClear;

  /// No description provided for @entriesFilters.
  ///
  /// In de, this message translates to:
  /// **'Filter'**
  String get entriesFilters;

  /// Badge on the filter button: how many filters besides the search are set.
  ///
  /// In de, this message translates to:
  /// **'{count} aktiv'**
  String entriesFiltersActive(int count);

  /// No description provided for @filterMember.
  ///
  /// In de, this message translates to:
  /// **'Person'**
  String get filterMember;

  /// No description provided for @filterMemberAny.
  ///
  /// In de, this message translates to:
  /// **'Alle Personen'**
  String get filterMemberAny;

  /// No description provided for @filterReset.
  ///
  /// In de, this message translates to:
  /// **'Filter zurücksetzen'**
  String get filterReset;

  /// No description provided for @entryPending.
  ///
  /// In de, this message translates to:
  /// **'Noch nicht übertragen'**
  String get entryPending;

  /// No description provided for @memberYou.
  ///
  /// In de, this message translates to:
  /// **'Du'**
  String get memberYou;

  /// No description provided for @memberRemoved.
  ///
  /// In de, this message translates to:
  /// **'{name} (ausgetreten)'**
  String memberRemoved(String name);

  /// No description provided for @entryPaidBy.
  ///
  /// In de, this message translates to:
  /// **'{name} hat bezahlt'**
  String entryPaidBy(String name);

  /// No description provided for @entryPaidByYou.
  ///
  /// In de, this message translates to:
  /// **'Du hast bezahlt'**
  String get entryPaidByYou;

  /// No description provided for @entryPaidByYouAnd.
  ///
  /// In de, this message translates to:
  /// **'Du und {name} habt bezahlt'**
  String entryPaidByYouAnd(String name);

  /// No description provided for @entryPaidByTwo.
  ///
  /// In de, this message translates to:
  /// **'{first} und {second} haben bezahlt'**
  String entryPaidByTwo(String first, String second);

  /// No description provided for @entryPaidByCount.
  ///
  /// In de, this message translates to:
  /// **'{count} Personen haben bezahlt'**
  String entryPaidByCount(int count);

  /// No description provided for @entryYouGet.
  ///
  /// In de, this message translates to:
  /// **'du bekommst {amount}'**
  String entryYouGet(String amount);

  /// No description provided for @entryYourShare.
  ///
  /// In de, this message translates to:
  /// **'dein Anteil {amount}'**
  String entryYourShare(String amount);

  /// No description provided for @entryYouOwe.
  ///
  /// In de, this message translates to:
  /// **'du schuldest {amount}'**
  String entryYouOwe(String amount);

  /// No description provided for @entryNotInvolved.
  ///
  /// In de, this message translates to:
  /// **'nicht beteiligt'**
  String get entryNotInvolved;

  /// No description provided for @entryPayment.
  ///
  /// In de, this message translates to:
  /// **'Zahlung'**
  String get entryPayment;

  /// No description provided for @entryOriginalAmount.
  ///
  /// In de, this message translates to:
  /// **'bezahlt in {amount}'**
  String entryOriginalAmount(String amount);

  /// No description provided for @entryPaymentFromTo.
  ///
  /// In de, this message translates to:
  /// **'{from} an {to}'**
  String entryPaymentFromTo(String from, String to);

  /// No description provided for @entryPaymentYouTo.
  ///
  /// In de, this message translates to:
  /// **'Du an {to}'**
  String entryPaymentYouTo(String to);

  /// No description provided for @entryPaymentToYou.
  ///
  /// In de, this message translates to:
  /// **'{from} an dich'**
  String entryPaymentToYou(String from);

  /// No description provided for @categoryNone.
  ///
  /// In de, this message translates to:
  /// **'Ohne Kategorie'**
  String get categoryNone;

  /// No description provided for @categoryGroceries.
  ///
  /// In de, this message translates to:
  /// **'Lebensmittel'**
  String get categoryGroceries;

  /// No description provided for @categoryRestaurants.
  ///
  /// In de, this message translates to:
  /// **'Restaurant & Café'**
  String get categoryRestaurants;

  /// No description provided for @categoryTransport.
  ///
  /// In de, this message translates to:
  /// **'Verkehr'**
  String get categoryTransport;

  /// No description provided for @categoryAccommodation.
  ///
  /// In de, this message translates to:
  /// **'Unterkunft'**
  String get categoryAccommodation;

  /// No description provided for @categoryActivities.
  ///
  /// In de, this message translates to:
  /// **'Freizeit'**
  String get categoryActivities;

  /// No description provided for @categoryShopping.
  ///
  /// In de, this message translates to:
  /// **'Einkäufe'**
  String get categoryShopping;

  /// No description provided for @categoryHousehold.
  ///
  /// In de, this message translates to:
  /// **'Haushalt'**
  String get categoryHousehold;

  /// No description provided for @categoryRent.
  ///
  /// In de, this message translates to:
  /// **'Miete'**
  String get categoryRent;

  /// No description provided for @categoryUtilities.
  ///
  /// In de, this message translates to:
  /// **'Nebenkosten'**
  String get categoryUtilities;

  /// No description provided for @categoryHealth.
  ///
  /// In de, this message translates to:
  /// **'Gesundheit'**
  String get categoryHealth;

  /// No description provided for @categoryGifts.
  ///
  /// In de, this message translates to:
  /// **'Geschenke'**
  String get categoryGifts;

  /// No description provided for @categoryOther.
  ///
  /// In de, this message translates to:
  /// **'Sonstiges'**
  String get categoryOther;

  /// No description provided for @signOutPendingTitle.
  ///
  /// In de, this message translates to:
  /// **'Nicht übertragene Änderungen'**
  String get signOutPendingTitle;

  /// No description provided for @signOutPendingBody.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 Änderung ist noch nicht beim Server und geht beim Abmelden verloren.} other{{count} Änderungen sind noch nicht beim Server und gehen beim Abmelden verloren.}}'**
  String signOutPendingBody(int count);

  /// No description provided for @signOutAnyway.
  ///
  /// In de, this message translates to:
  /// **'Trotzdem abmelden'**
  String get signOutAnyway;

  /// No description provided for @accountDeleteTitle.
  ///
  /// In de, this message translates to:
  /// **'Konto löschen'**
  String get accountDeleteTitle;

  /// No description provided for @accountDeleteBlocked.
  ///
  /// In de, this message translates to:
  /// **'Du bist der einzige Admin dieser Gruppen. Mach dort zuerst jemand anderen zum Admin:'**
  String get accountDeleteBlocked;

  /// No description provided for @accountDeletePlaceholders.
  ///
  /// In de, this message translates to:
  /// **'In deinen Gruppen bleibst du als Person ohne Konto mit deinem Namen. Ausgaben, Zahlungen und Salden bleiben erhalten.'**
  String get accountDeletePlaceholders;

  /// No description provided for @accountDeleteGroups.
  ///
  /// In de, this message translates to:
  /// **'Gruppen, in denen sonst niemand ein Konto hat, werden gelöscht: {groups}.'**
  String accountDeleteGroups(String groups);

  /// No description provided for @accountDeleteProviderToo.
  ///
  /// In de, this message translates to:
  /// **'Dein Anmeldekonto wird ebenfalls gelöscht.'**
  String get accountDeleteProviderToo;

  /// No description provided for @accountDeleteProviderStays.
  ///
  /// In de, this message translates to:
  /// **'Dein Konto beim Anmeldedienst bleibt bestehen. Lösche es bei Bedarf dort.'**
  String get accountDeleteProviderStays;

  /// No description provided for @accountDeletePending.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 Änderung ist noch nicht beim Server und geht verloren.} other{{count} Änderungen sind noch nicht beim Server und gehen verloren.}}'**
  String accountDeletePending(int count);

  /// No description provided for @accountDeleteConfirm.
  ///
  /// In de, this message translates to:
  /// **'Zum Bestätigen „{word}“ eingeben'**
  String accountDeleteConfirm(String word);

  /// No description provided for @accountDeleteWord.
  ///
  /// In de, this message translates to:
  /// **'LÖSCHEN'**
  String get accountDeleteWord;

  /// No description provided for @accountDeleteFinal.
  ///
  /// In de, this message translates to:
  /// **'Konto endgültig löschen'**
  String get accountDeleteFinal;

  /// No description provided for @accountDeleted.
  ///
  /// In de, this message translates to:
  /// **'Dein Konto ist gelöscht.'**
  String get accountDeleted;

  /// No description provided for @syncIssueExpenseUnnamed.
  ///
  /// In de, this message translates to:
  /// **'Ausgabe'**
  String get syncIssueExpenseUnnamed;

  /// No description provided for @syncIssueCategoryUnnamed.
  ///
  /// In de, this message translates to:
  /// **'Kategorie'**
  String get syncIssueCategoryUnnamed;

  /// No description provided for @syncIssueChange.
  ///
  /// In de, this message translates to:
  /// **'Änderung'**
  String get syncIssueChange;

  /// No description provided for @entryAdd.
  ///
  /// In de, this message translates to:
  /// **'Eintragen'**
  String get entryAdd;

  /// No description provided for @entryAddLabel.
  ///
  /// In de, this message translates to:
  /// **'Ausgabe oder Zahlung eintragen'**
  String get entryAddLabel;

  /// No description provided for @entryKind.
  ///
  /// In de, this message translates to:
  /// **'Ausgabe oder Zahlung'**
  String get entryKind;

  /// No description provided for @entryKindExpense.
  ///
  /// In de, this message translates to:
  /// **'Ausgabe'**
  String get entryKindExpense;

  /// No description provided for @entryKindPayment.
  ///
  /// In de, this message translates to:
  /// **'Zahlung'**
  String get entryKindPayment;

  /// No description provided for @expenseCreateTitle.
  ///
  /// In de, this message translates to:
  /// **'Ausgabe erfassen'**
  String get expenseCreateTitle;

  /// No description provided for @expenseEditTitle.
  ///
  /// In de, this message translates to:
  /// **'Ausgabe bearbeiten'**
  String get expenseEditTitle;

  /// No description provided for @expenseViewTitle.
  ///
  /// In de, this message translates to:
  /// **'Ausgabe'**
  String get expenseViewTitle;

  /// No description provided for @expenseTitle.
  ///
  /// In de, this message translates to:
  /// **'Wofür?'**
  String get expenseTitle;

  /// No description provided for @expenseTitleHint.
  ///
  /// In de, this message translates to:
  /// **'z. B. Abendessen'**
  String get expenseTitleHint;

  /// No description provided for @expenseTitleInvalid.
  ///
  /// In de, this message translates to:
  /// **'Der Titel braucht 1 bis 200 Zeichen.'**
  String get expenseTitleInvalid;

  /// No description provided for @amount.
  ///
  /// In de, this message translates to:
  /// **'Betrag'**
  String get amount;

  /// No description provided for @amountInvalid.
  ///
  /// In de, this message translates to:
  /// **'Gib einen Betrag über null ein, mit höchstens so vielen Nachkommastellen wie die Währung.'**
  String get amountInvalid;

  /// No description provided for @currency.
  ///
  /// In de, this message translates to:
  /// **'Währung'**
  String get currency;

  /// No description provided for @date.
  ///
  /// In de, this message translates to:
  /// **'Datum'**
  String get date;

  /// No description provided for @category.
  ///
  /// In de, this message translates to:
  /// **'Kategorie'**
  String get category;

  /// No description provided for @payer.
  ///
  /// In de, this message translates to:
  /// **'Bezahlt von'**
  String get payer;

  /// No description provided for @payersSeveral.
  ///
  /// In de, this message translates to:
  /// **'Mehrere haben bezahlt'**
  String get payersSeveral;

  /// No description provided for @payersHint.
  ///
  /// In de, this message translates to:
  /// **'Zusammen ergeben die Beträge die Summe. Offene Werte teilen sich den Rest; was du eintippst, wird gesperrt.'**
  String get payersHint;

  /// No description provided for @payersNone.
  ///
  /// In de, this message translates to:
  /// **'Mindestens eine Person muss bezahlt haben.'**
  String get payersNone;

  /// No description provided for @split.
  ///
  /// In de, this message translates to:
  /// **'Aufteilen'**
  String get split;

  /// No description provided for @splitEqual.
  ///
  /// In de, this message translates to:
  /// **'Gleich'**
  String get splitEqual;

  /// No description provided for @splitShares.
  ///
  /// In de, this message translates to:
  /// **'Anteile'**
  String get splitShares;

  /// No description provided for @splitPercent.
  ///
  /// In de, this message translates to:
  /// **'Prozent'**
  String get splitPercent;

  /// No description provided for @splitExact.
  ///
  /// In de, this message translates to:
  /// **'Beträge'**
  String get splitExact;

  /// No description provided for @splitEqualHint.
  ///
  /// In de, this message translates to:
  /// **'Alle Ausgewählten zahlen gleich viel.'**
  String get splitEqualHint;

  /// No description provided for @splitSharesHint.
  ///
  /// In de, this message translates to:
  /// **'Zum Beispiel 2 für ein Paar, 1 für eine Person.'**
  String get splitSharesHint;

  /// No description provided for @splitPercentHint.
  ///
  /// In de, this message translates to:
  /// **'Zusammen 100 %. Offene Werte teilen sich den Rest; was du eintippst, wird gesperrt.'**
  String get splitPercentHint;

  /// No description provided for @splitExactHint.
  ///
  /// In de, this message translates to:
  /// **'Zusammen der ganze Betrag. Offene Werte teilen sich den Rest; was du eintippst, wird gesperrt.'**
  String get splitExactHint;

  /// No description provided for @splitValueShares.
  ///
  /// In de, this message translates to:
  /// **'Anteile von {name}'**
  String splitValueShares(String name);

  /// No description provided for @splitValuePercent.
  ///
  /// In de, this message translates to:
  /// **'Prozent von {name}'**
  String splitValuePercent(String name);

  /// No description provided for @splitValueExact.
  ///
  /// In de, this message translates to:
  /// **'Betrag von {name}'**
  String splitValueExact(String name);

  /// No description provided for @splitPercentOpen.
  ///
  /// In de, this message translates to:
  /// **'Noch {percent} % offen.'**
  String splitPercentOpen(String percent);

  /// No description provided for @splitPercentOver.
  ///
  /// In de, this message translates to:
  /// **'{percent} % zu viel.'**
  String splitPercentOver(String percent);

  /// No description provided for @splitExactOpen.
  ///
  /// In de, this message translates to:
  /// **'Noch {amount} offen.'**
  String splitExactOpen(String amount);

  /// No description provided for @splitExactOver.
  ///
  /// In de, this message translates to:
  /// **'{amount} zu viel.'**
  String splitExactOver(String amount);

  /// No description provided for @splitNoParticipants.
  ///
  /// In de, this message translates to:
  /// **'Mindestens eine Person muss beteiligt sein.'**
  String get splitNoParticipants;

  /// No description provided for @splitInvalidValue.
  ///
  /// In de, this message translates to:
  /// **'Prüfe die Werte bei: {names}.'**
  String splitInvalidValue(String names);

  /// No description provided for @splitLock.
  ///
  /// In de, this message translates to:
  /// **'Wert von {name} sperren'**
  String splitLock(String name);

  /// No description provided for @splitUnlock.
  ///
  /// In de, this message translates to:
  /// **'Wert von {name} freigeben'**
  String splitUnlock(String name);

  /// No description provided for @splitZeroValue.
  ///
  /// In de, this message translates to:
  /// **'Für {names} bleibt nichts übrig. Gib einen Wert frei oder nimm das Häkchen weg.'**
  String splitZeroValue(String names);

  /// No description provided for @note.
  ///
  /// In de, this message translates to:
  /// **'Notiz (optional)'**
  String get note;

  /// No description provided for @noteTooLong.
  ///
  /// In de, this message translates to:
  /// **'Die Notiz darf höchstens 2000 Zeichen haben.'**
  String get noteTooLong;

  /// No description provided for @rateLoading.
  ///
  /// In de, this message translates to:
  /// **'Kurs wird geladen …'**
  String get rateLoading;

  /// No description provided for @rateEcb.
  ///
  /// In de, this message translates to:
  /// **'EZB-Kurs vom {date}: 1 {from} = {rate} {to}'**
  String rateEcb(String date, String from, String rate, String to);

  /// No description provided for @rateStored.
  ///
  /// In de, this message translates to:
  /// **'Gespeicherter EZB-Kurs: 1 {from} = {rate} {to}'**
  String rateStored(String from, String rate, String to);

  /// No description provided for @rateEstimate.
  ///
  /// In de, this message translates to:
  /// **'Offline geschätzt mit dem EZB-Kurs vom {date}: 1 {from} = {rate} {to}. Beim Übertragen setzt der Server den Tageskurs ein.'**
  String rateEstimate(String date, String from, String rate, String to);

  /// No description provided for @rateConverted.
  ///
  /// In de, this message translates to:
  /// **'Das sind {amount}.'**
  String rateConverted(String amount);

  /// No description provided for @rateConvertedEstimate.
  ///
  /// In de, this message translates to:
  /// **'Das sind etwa {amount}.'**
  String rateConvertedEstimate(String amount);

  /// No description provided for @rateUnavailable.
  ///
  /// In de, this message translates to:
  /// **'Für diesen Tag hat der Server keinen EZB-Kurs. Gib ihn selbst ein.'**
  String get rateUnavailable;

  /// No description provided for @rateFailed.
  ///
  /// In de, this message translates to:
  /// **'Offline lässt sich der EZB-Kurs nicht laden. Gib ihn selbst ein.'**
  String get rateFailed;

  /// No description provided for @rateManual.
  ///
  /// In de, this message translates to:
  /// **'Eigenen Kurs verwenden'**
  String get rateManual;

  /// No description provided for @rateLabel.
  ///
  /// In de, this message translates to:
  /// **'Kurs: 1 {from} in {to}'**
  String rateLabel(String from, String to);

  /// No description provided for @rateInvalid.
  ///
  /// In de, this message translates to:
  /// **'Gib eine Zahl über null ein, mit höchstens 10 Nachkommastellen.'**
  String get rateInvalid;

  /// No description provided for @save.
  ///
  /// In de, this message translates to:
  /// **'Speichern'**
  String get save;

  /// No description provided for @delete.
  ///
  /// In de, this message translates to:
  /// **'Löschen'**
  String get delete;

  /// No description provided for @deleteConfirmTitle.
  ///
  /// In de, this message translates to:
  /// **'Wirklich löschen?'**
  String get deleteConfirmTitle;

  /// No description provided for @expenseDeleteConfirm.
  ///
  /// In de, this message translates to:
  /// **'„{title}“ wird für alle in der Gruppe gelöscht.'**
  String expenseDeleteConfirm(String title);

  /// No description provided for @paymentDeleteConfirm.
  ///
  /// In de, this message translates to:
  /// **'Die Zahlung wird für alle in der Gruppe gelöscht.'**
  String get paymentDeleteConfirm;

  /// No description provided for @entryCreatedBy.
  ///
  /// In de, this message translates to:
  /// **'Erfasst von {name}'**
  String entryCreatedBy(String name);

  /// No description provided for @paymentCreateTitle.
  ///
  /// In de, this message translates to:
  /// **'Zahlung erfassen'**
  String get paymentCreateTitle;

  /// No description provided for @paymentEditTitle.
  ///
  /// In de, this message translates to:
  /// **'Zahlung bearbeiten'**
  String get paymentEditTitle;

  /// No description provided for @paymentViewTitle.
  ///
  /// In de, this message translates to:
  /// **'Zahlung'**
  String get paymentViewTitle;

  /// No description provided for @paymentDescription.
  ///
  /// In de, this message translates to:
  /// **'Geld, das eine Person einer anderen gegeben hat, etwa zum Ausgleich.'**
  String get paymentDescription;

  /// No description provided for @paymentFrom.
  ///
  /// In de, this message translates to:
  /// **'Wer hat gezahlt?'**
  String get paymentFrom;

  /// No description provided for @paymentTo.
  ///
  /// In de, this message translates to:
  /// **'An wen?'**
  String get paymentTo;

  /// No description provided for @paymentSameMember.
  ///
  /// In de, this message translates to:
  /// **'Wähle zwei verschiedene Personen.'**
  String get paymentSameMember;

  /// No description provided for @expenseReadOnly.
  ///
  /// In de, this message translates to:
  /// **'Nur Admins und wer die Ausgabe erfasst oder bezahlt hat, dürfen sie ändern.'**
  String get expenseReadOnly;

  /// No description provided for @paymentReadOnly.
  ///
  /// In de, this message translates to:
  /// **'Nur Admins und wer die Zahlung erfasst, gezahlt oder bekommen hat, dürfen sie ändern.'**
  String get paymentReadOnly;

  /// No description provided for @entryEstimated.
  ///
  /// In de, this message translates to:
  /// **'≈ {amount}'**
  String entryEstimated(String amount);

  /// No description provided for @entryEstimatedHint.
  ///
  /// In de, this message translates to:
  /// **'Geschätzt. Der Server setzt den Kurs beim Übertragen.'**
  String get entryEstimatedHint;

  /// No description provided for @entryGone.
  ///
  /// In de, this message translates to:
  /// **'Diesen Eintrag gibt es nicht mehr.'**
  String get entryGone;

  /// No description provided for @entrySaveFailed.
  ///
  /// In de, this message translates to:
  /// **'Speichern fehlgeschlagen. Versuche es noch einmal.'**
  String get entrySaveFailed;

  /// No description provided for @rateMissing.
  ///
  /// In de, this message translates to:
  /// **'Der Kurs fehlt noch. Warte kurz oder gib ihn selbst ein.'**
  String get rateMissing;

  /// No description provided for @tabEntries.
  ///
  /// In de, this message translates to:
  /// **'Ausgaben'**
  String get tabEntries;

  /// No description provided for @tabBalances.
  ///
  /// In de, this message translates to:
  /// **'Salden'**
  String get tabBalances;

  /// No description provided for @tabMembers.
  ///
  /// In de, this message translates to:
  /// **'Mitglieder'**
  String get tabMembers;

  /// No description provided for @groupSettings.
  ///
  /// In de, this message translates to:
  /// **'Gruppeneinstellungen'**
  String get groupSettings;

  /// No description provided for @myBalanceGets.
  ///
  /// In de, this message translates to:
  /// **'Du bekommst {amount}'**
  String myBalanceGets(String amount);

  /// No description provided for @myBalanceOwes.
  ///
  /// In de, this message translates to:
  /// **'Du schuldest {amount}'**
  String myBalanceOwes(String amount);

  /// No description provided for @myBalanceSettled.
  ///
  /// In de, this message translates to:
  /// **'Du bist quitt.'**
  String get myBalanceSettled;

  /// No description provided for @balancesShow.
  ///
  /// In de, this message translates to:
  /// **'Abrechnen'**
  String get balancesShow;

  /// No description provided for @balancesTitle.
  ///
  /// In de, this message translates to:
  /// **'Salden'**
  String get balancesTitle;

  /// No description provided for @balanceGets.
  ///
  /// In de, this message translates to:
  /// **'bekommt'**
  String get balanceGets;

  /// No description provided for @balanceOwes.
  ///
  /// In de, this message translates to:
  /// **'schuldet'**
  String get balanceOwes;

  /// No description provided for @balanceSettled.
  ///
  /// In de, this message translates to:
  /// **'quitt'**
  String get balanceSettled;

  /// No description provided for @balancesEstimated.
  ///
  /// In de, this message translates to:
  /// **'Enthält offline geschätzte Beträge. Sie werden genau, sobald alles übertragen ist.'**
  String get balancesEstimated;

  /// No description provided for @transfersTitle.
  ///
  /// In de, this message translates to:
  /// **'So wird abgerechnet'**
  String get transfersTitle;

  /// No description provided for @transfersHint.
  ///
  /// In de, this message translates to:
  /// **'Mit diesen Zahlungen sind alle quitt. Erfasse jede Zahlung, sobald sie erledigt ist.'**
  String get transfersHint;

  /// No description provided for @transfersNone.
  ///
  /// In de, this message translates to:
  /// **'Alle sind quitt.'**
  String get transfersNone;

  /// No description provided for @transferRecord.
  ///
  /// In de, this message translates to:
  /// **'Als bezahlt erfassen'**
  String get transferRecord;

  /// No description provided for @transferRecordLabel.
  ///
  /// In de, this message translates to:
  /// **'Zahlung von {from} an {to} über {amount} erfassen'**
  String transferRecordLabel(String from, String to, String amount);

  /// No description provided for @transferRecordDescription.
  ///
  /// In de, this message translates to:
  /// **'Betrag und Personen sind vorausgefüllt. Passe sie an, falls anders bezahlt wurde.'**
  String get transferRecordDescription;

  /// No description provided for @memberOwner.
  ///
  /// In de, this message translates to:
  /// **'Admin'**
  String get memberOwner;

  /// No description provided for @memberPlaceholder.
  ///
  /// In de, this message translates to:
  /// **'ohne Konto'**
  String get memberPlaceholder;

  /// No description provided for @membersPlaceholderHint.
  ///
  /// In de, this message translates to:
  /// **'Personen ohne Konto sind nur ein Name. Lädst du sie später persönlich ein, übernehmen sie ihre Ausgaben und ihren Saldo.'**
  String get membersPlaceholderHint;

  /// No description provided for @memberActions.
  ///
  /// In de, this message translates to:
  /// **'Aktionen für {name}'**
  String memberActions(String name);

  /// No description provided for @memberRename.
  ///
  /// In de, this message translates to:
  /// **'Umbenennen'**
  String get memberRename;

  /// No description provided for @memberMakeOwner.
  ///
  /// In de, this message translates to:
  /// **'Zum Admin machen'**
  String get memberMakeOwner;

  /// No description provided for @memberMakeMember.
  ///
  /// In de, this message translates to:
  /// **'Admin-Rechte entziehen'**
  String get memberMakeMember;

  /// No description provided for @memberStepDown.
  ///
  /// In de, this message translates to:
  /// **'Admin-Rechte abgeben'**
  String get memberStepDown;

  /// No description provided for @memberRemove.
  ///
  /// In de, this message translates to:
  /// **'Entfernen'**
  String get memberRemove;

  /// No description provided for @memberRemoveTitle.
  ///
  /// In de, this message translates to:
  /// **'{name} entfernen?'**
  String memberRemoveTitle(String name);

  /// No description provided for @memberRemoveQuestion.
  ///
  /// In de, this message translates to:
  /// **'{name} sieht die Gruppe dann nicht mehr. Ausgaben, Zahlungen und Saldo bleiben erhalten.'**
  String memberRemoveQuestion(String name);

  /// No description provided for @placeholderAdd.
  ///
  /// In de, this message translates to:
  /// **'Person ohne Konto'**
  String get placeholderAdd;

  /// No description provided for @placeholderAddTitle.
  ///
  /// In de, this message translates to:
  /// **'Person ohne Konto hinzufügen'**
  String get placeholderAddTitle;

  /// No description provided for @placeholderAddDescription.
  ///
  /// In de, this message translates to:
  /// **'Für alle ohne Konto.'**
  String get placeholderAddDescription;

  /// No description provided for @placeholderAddSubmit.
  ///
  /// In de, this message translates to:
  /// **'Hinzufügen'**
  String get placeholderAddSubmit;

  /// No description provided for @placeholderRenameTitle.
  ///
  /// In de, this message translates to:
  /// **'Umbenennen'**
  String get placeholderRenameTitle;

  /// No description provided for @memberNameInvalid.
  ///
  /// In de, this message translates to:
  /// **'Der Name braucht 1 bis 100 Zeichen.'**
  String get memberNameInvalid;

  /// No description provided for @settingsReadOnly.
  ///
  /// In de, this message translates to:
  /// **'Nur Admins ändern diese Einstellungen.'**
  String get settingsReadOnly;

  /// No description provided for @settingsCurrencyHint.
  ///
  /// In de, this message translates to:
  /// **'Nur änderbar, solange es keine Ausgaben oder Zahlungen gibt.'**
  String get settingsCurrencyHint;

  /// No description provided for @settingsPermissions.
  ///
  /// In de, this message translates to:
  /// **'Was Mitglieder dürfen'**
  String get settingsPermissions;

  /// No description provided for @settingsPermissionsHint.
  ///
  /// In de, this message translates to:
  /// **'Admins dürfen immer alles.'**
  String get settingsPermissionsHint;

  /// No description provided for @permissionInvite.
  ///
  /// In de, this message translates to:
  /// **'Leute einladen'**
  String get permissionInvite;

  /// No description provided for @permissionInviteHint.
  ///
  /// In de, this message translates to:
  /// **'Einladungslinks erstellen. Ausgeschaltet werden die Links der Mitglieder ungültig.'**
  String get permissionInviteHint;

  /// No description provided for @permissionManageMembers.
  ///
  /// In de, this message translates to:
  /// **'Mitglieder verwalten'**
  String get permissionManageMembers;

  /// No description provided for @permissionManageMembersHint.
  ///
  /// In de, this message translates to:
  /// **'Personen ohne Konto hinzufügen, umbenennen und entfernen; Mitglieder ohne Admin-Rechte entfernen.'**
  String get permissionManageMembersHint;

  /// No description provided for @permissionEditAll.
  ///
  /// In de, this message translates to:
  /// **'Alle Einträge bearbeiten'**
  String get permissionEditAll;

  /// No description provided for @permissionEditAllHint.
  ///
  /// In de, this message translates to:
  /// **'Sonst nur, was sie selbst erfasst oder bezahlt haben.'**
  String get permissionEditAllHint;

  /// No description provided for @settingsSaved.
  ///
  /// In de, this message translates to:
  /// **'Gespeichert'**
  String get settingsSaved;

  /// No description provided for @settingsOnline.
  ///
  /// In de, this message translates to:
  /// **'Änderungen an Gruppe und Mitgliedern brauchen eine Verbindung zum Server.'**
  String get settingsOnline;

  /// No description provided for @leaveHint.
  ///
  /// In de, this message translates to:
  /// **'Deine Ausgaben, Zahlungen und dein Saldo bleiben. Mit einer neuen Einladung kommst du zurück.'**
  String get leaveHint;

  /// No description provided for @leaveSubmit.
  ///
  /// In de, this message translates to:
  /// **'Gruppe verlassen'**
  String get leaveSubmit;

  /// No description provided for @leaveConfirmTitle.
  ///
  /// In de, this message translates to:
  /// **'„{group}“ verlassen?'**
  String leaveConfirmTitle(String group);

  /// No description provided for @leaveConfirmQuestion.
  ///
  /// In de, this message translates to:
  /// **'Du siehst die Gruppe dann nicht mehr. Ein offener Saldo bleibt.'**
  String get leaveConfirmQuestion;

  /// No description provided for @groupDeleteHint.
  ///
  /// In de, this message translates to:
  /// **'Löscht die Gruppe mit allen Ausgaben, Zahlungen und Belegen, für alle Mitglieder.'**
  String get groupDeleteHint;

  /// No description provided for @groupDeleteSubmit.
  ///
  /// In de, this message translates to:
  /// **'Gruppe löschen'**
  String get groupDeleteSubmit;

  /// No description provided for @groupDeleteConfirmTitle.
  ///
  /// In de, this message translates to:
  /// **'„{group}“ löschen?'**
  String groupDeleteConfirmTitle(String group);

  /// No description provided for @groupDeleteConfirmQuestion.
  ///
  /// In de, this message translates to:
  /// **'Alle Mitglieder verlieren die Gruppe mit allen Einträgen. Das lässt sich nicht rückgängig machen.'**
  String get groupDeleteConfirmQuestion;

  /// No description provided for @errorLastOwner.
  ///
  /// In de, this message translates to:
  /// **'Die Gruppe braucht einen Admin. Mach zuerst jemand anderen zum Admin oder lösche die Gruppe.'**
  String get errorLastOwner;

  /// No description provided for @errorBaseCurrencyLocked.
  ///
  /// In de, this message translates to:
  /// **'Die Währung ist fest, weil die Gruppe schon Ausgaben oder Zahlungen hat.'**
  String get errorBaseCurrencyLocked;

  /// No description provided for @errorGroupFull.
  ///
  /// In de, this message translates to:
  /// **'Die Gruppe ist voll. Mehr Mitglieder lässt dieser Server nicht zu.'**
  String get errorGroupFull;

  /// No description provided for @errorTooManyGroups.
  ///
  /// In de, this message translates to:
  /// **'Du bist schon in so vielen Gruppen, wie dieser Server erlaubt. Verlass eine Gruppe, bevor du eine neue anlegst oder einer beitrittst.'**
  String get errorTooManyGroups;

  /// No description provided for @errorTooManyInvites.
  ///
  /// In de, this message translates to:
  /// **'Die Gruppe hat schon 50 offene Einladungslinks. Widerrufe zuerst einen.'**
  String get errorTooManyInvites;

  /// No description provided for @errorTooManyAiClients.
  ///
  /// In de, this message translates to:
  /// **'Du hast schon so viele KI-Apps und Schlüssel, wie dieser Server erlaubt. Entferne zuerst eine App oder widerrufe einen Schlüssel.'**
  String get errorTooManyAiClients;

  /// No description provided for @errorUnsentChanges.
  ///
  /// In de, this message translates to:
  /// **'Deine Änderungen in dieser Gruppe sind noch nicht übertragen. Warte darauf oder verwirf sie.'**
  String get errorUnsentChanges;

  /// No description provided for @inviteCreate.
  ///
  /// In de, this message translates to:
  /// **'Einladen'**
  String get inviteCreate;

  /// No description provided for @inviteTitle.
  ///
  /// In de, this message translates to:
  /// **'Leute einladen'**
  String get inviteTitle;

  /// No description provided for @inviteDescription.
  ///
  /// In de, this message translates to:
  /// **'Mit dem Link kann jeder der Gruppe beitreten, solange er gilt.'**
  String get inviteDescription;

  /// No description provided for @invitePersonalTitle.
  ///
  /// In de, this message translates to:
  /// **'{name} einladen'**
  String invitePersonalTitle(String name);

  /// No description provided for @invitePersonalDescription.
  ///
  /// In de, this message translates to:
  /// **'Wer den Link öffnet, wird zu {name} und übernimmt Ausgaben und Saldo. Er gilt einmal.'**
  String invitePersonalDescription(String name);

  /// No description provided for @inviteLifetime.
  ///
  /// In de, this message translates to:
  /// **'Gültig für'**
  String get inviteLifetime;

  /// No description provided for @inviteHours.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 Stunde} other{{count} Stunden}}'**
  String inviteHours(int count);

  /// No description provided for @inviteDays.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 Tag} other{{count} Tage}}'**
  String inviteDays(int count);

  /// No description provided for @inviteMaxUses.
  ///
  /// In de, this message translates to:
  /// **'Wie oft nutzbar'**
  String get inviteMaxUses;

  /// No description provided for @inviteUsesAny.
  ///
  /// In de, this message translates to:
  /// **'Beliebig oft'**
  String get inviteUsesAny;

  /// No description provided for @inviteUsesLimit.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{Einmal} other{Höchstens {count}-mal}}'**
  String inviteUsesLimit(int count);

  /// No description provided for @inviteCreateSubmit.
  ///
  /// In de, this message translates to:
  /// **'Link erstellen'**
  String get inviteCreateSubmit;

  /// No description provided for @inviteLink.
  ///
  /// In de, this message translates to:
  /// **'Einladungslink'**
  String get inviteLink;

  /// No description provided for @inviteLinkHint.
  ///
  /// In de, this message translates to:
  /// **'Gültig bis {date}. Der Link erscheint nur jetzt: Kopiere oder teile ihn gleich.'**
  String inviteLinkHint(String date);

  /// No description provided for @inviteCopy.
  ///
  /// In de, this message translates to:
  /// **'Link kopieren'**
  String get inviteCopy;

  /// No description provided for @inviteCopied.
  ///
  /// In de, this message translates to:
  /// **'Link kopiert'**
  String get inviteCopied;

  /// No description provided for @inviteShare.
  ///
  /// In de, this message translates to:
  /// **'Teilen'**
  String get inviteShare;

  /// No description provided for @inviteShareText.
  ///
  /// In de, this message translates to:
  /// **'Komm in die Gruppe „{group}“ bei Schplitt: {link}'**
  String inviteShareText(String group, String link);

  /// No description provided for @inviteQrLabel.
  ///
  /// In de, this message translates to:
  /// **'QR-Code mit dem Einladungslink'**
  String get inviteQrLabel;

  /// No description provided for @inviteQrHint.
  ///
  /// In de, this message translates to:
  /// **'Oder mit der Kamera scannen.'**
  String get inviteQrHint;

  /// No description provided for @invitesTitle.
  ///
  /// In de, this message translates to:
  /// **'Offene Einladungen'**
  String get invitesTitle;

  /// No description provided for @invitesNone.
  ///
  /// In de, this message translates to:
  /// **'Keine offenen Einladungen.'**
  String get invitesNone;

  /// No description provided for @inviteGeneral.
  ///
  /// In de, this message translates to:
  /// **'Einladungslink'**
  String get inviteGeneral;

  /// No description provided for @invitePersonalFor.
  ///
  /// In de, this message translates to:
  /// **'Persönlich für {name}'**
  String invitePersonalFor(String name);

  /// No description provided for @inviteCreatedBy.
  ///
  /// In de, this message translates to:
  /// **'Von {name}'**
  String inviteCreatedBy(String name);

  /// No description provided for @inviteUntil.
  ///
  /// In de, this message translates to:
  /// **'bis {date}'**
  String inviteUntil(String date);

  /// No description provided for @inviteUses.
  ///
  /// In de, this message translates to:
  /// **'{uses}-mal genutzt'**
  String inviteUses(int uses);

  /// No description provided for @inviteUsesOf.
  ///
  /// In de, this message translates to:
  /// **'{uses} von {max} genutzt'**
  String inviteUsesOf(int uses, int max);

  /// No description provided for @inviteRevoke.
  ///
  /// In de, this message translates to:
  /// **'Widerrufen'**
  String get inviteRevoke;

  /// No description provided for @inviteRevoked.
  ///
  /// In de, this message translates to:
  /// **'Einladung widerrufen'**
  String get inviteRevoked;

  /// No description provided for @memberInvitePersonal.
  ///
  /// In de, this message translates to:
  /// **'Persönlich einladen'**
  String get memberInvitePersonal;

  /// No description provided for @invitePageTitle.
  ///
  /// In de, this message translates to:
  /// **'Einladung'**
  String get invitePageTitle;

  /// No description provided for @inviteFrom.
  ///
  /// In de, this message translates to:
  /// **'{name} lädt dich ein in'**
  String inviteFrom(String name);

  /// No description provided for @inviteMemberCount.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 Mitglied} other{{count} Mitglieder}}'**
  String inviteMemberCount(int count);

  /// No description provided for @inviteValidUntil.
  ///
  /// In de, this message translates to:
  /// **'gültig bis {date}'**
  String inviteValidUntil(String date);

  /// No description provided for @inviteAsPlaceholder.
  ///
  /// In de, this message translates to:
  /// **'Du trittst als {name} bei und übernimmst Ausgaben und Saldo unter diesem Namen.'**
  String inviteAsPlaceholder(String name);

  /// No description provided for @inviteJoin.
  ///
  /// In de, this message translates to:
  /// **'Beitreten'**
  String get inviteJoin;

  /// No description provided for @inviteSignIn.
  ///
  /// In de, this message translates to:
  /// **'Anmelden und beitreten'**
  String get inviteSignIn;

  /// No description provided for @inviteSignInHint.
  ///
  /// In de, this message translates to:
  /// **'Melde dich an, um beizutreten. Ohne Konto legst du bei der Anmeldung eins an.'**
  String get inviteSignInHint;

  /// No description provided for @inviteServer.
  ///
  /// In de, this message translates to:
  /// **'Diese Einladung gehört zum Server {host}.'**
  String inviteServer(String host);

  /// No description provided for @inviteConnectedTo.
  ///
  /// In de, this message translates to:
  /// **'Die App ist gerade mit {host} verbunden.'**
  String inviteConnectedTo(String host);

  /// No description provided for @inviteConnect.
  ///
  /// In de, this message translates to:
  /// **'Mit {host} verbinden und anmelden'**
  String inviteConnect(String host);

  /// No description provided for @inviteSignOutFirst.
  ///
  /// In de, this message translates to:
  /// **'Melde dich unter „Konto“ ab und verbinde die App mit {host}, um beizutreten.'**
  String inviteSignOutFirst(String host);

  /// No description provided for @inviteInvalidTitle.
  ///
  /// In de, this message translates to:
  /// **'Dieser Link funktioniert nicht'**
  String get inviteInvalidTitle;

  /// No description provided for @inviteInvalid.
  ///
  /// In de, this message translates to:
  /// **'Die Einladung ist abgelaufen, aufgebraucht oder widerrufen. Bitte um einen neuen Link.'**
  String get inviteInvalid;

  /// No description provided for @inviteMissing.
  ///
  /// In de, this message translates to:
  /// **'Öffne den Einladungslink noch einmal vollständig.'**
  String get inviteMissing;

  /// No description provided for @inviteRefusedTitle.
  ///
  /// In de, this message translates to:
  /// **'Du kannst diese Einladung nicht annehmen'**
  String get inviteRefusedTitle;

  /// No description provided for @inviteAlreadyMember.
  ///
  /// In de, this message translates to:
  /// **'Du bist oder warst schon Mitglied dieser Gruppe. Eine persönliche Einladung geht dann nicht.'**
  String get inviteAlreadyMember;

  /// No description provided for @inviteJoinedLater.
  ///
  /// In de, this message translates to:
  /// **'Beigetreten. Die Gruppe erscheint nach dem nächsten Abgleich.'**
  String get inviteJoinedLater;

  /// No description provided for @inviteToGroups.
  ///
  /// In de, this message translates to:
  /// **'Zu deinen Gruppen'**
  String get inviteToGroups;

  /// No description provided for @inviteJoinWithLink.
  ///
  /// In de, this message translates to:
  /// **'Mit Link beitreten'**
  String get inviteJoinWithLink;

  /// No description provided for @invitePasteHint.
  ///
  /// In de, this message translates to:
  /// **'Füge den Einladungslink ein.'**
  String get invitePasteHint;

  /// No description provided for @invitePasteInvalid.
  ///
  /// In de, this message translates to:
  /// **'Das ist kein vollständiger Einladungslink.'**
  String get invitePasteInvalid;

  /// No description provided for @inviteOpen.
  ///
  /// In de, this message translates to:
  /// **'Öffnen'**
  String get inviteOpen;

  /// No description provided for @inviteOtherServerTitle.
  ///
  /// In de, this message translates to:
  /// **'Einladung für einen anderen Server'**
  String get inviteOtherServerTitle;

  /// No description provided for @receiptsTitle.
  ///
  /// In de, this message translates to:
  /// **'Belege'**
  String get receiptsTitle;

  /// No description provided for @receiptsHint.
  ///
  /// In de, this message translates to:
  /// **'Fotos oder PDFs bis {size}. Fotos werden verkleinert, Aufnahmeort und andere Metadaten entfernt.'**
  String receiptsHint(String size);

  /// No description provided for @receiptsLimit.
  ///
  /// In de, this message translates to:
  /// **'Eine Ausgabe hat höchstens {count} Belege.'**
  String receiptsLimit(int count);

  /// No description provided for @receiptAdd.
  ///
  /// In de, this message translates to:
  /// **'Beleg anhängen'**
  String get receiptAdd;

  /// No description provided for @receiptCamera.
  ///
  /// In de, this message translates to:
  /// **'Foto aufnehmen'**
  String get receiptCamera;

  /// No description provided for @receiptGallery.
  ///
  /// In de, this message translates to:
  /// **'Aus der Galerie'**
  String get receiptGallery;

  /// No description provided for @receiptFile.
  ///
  /// In de, this message translates to:
  /// **'PDF oder andere Datei'**
  String get receiptFile;

  /// No description provided for @receiptPhoto.
  ///
  /// In de, this message translates to:
  /// **'Foto'**
  String get receiptPhoto;

  /// No description provided for @receiptPdf.
  ///
  /// In de, this message translates to:
  /// **'PDF'**
  String get receiptPdf;

  /// No description provided for @receiptPreparing.
  ///
  /// In de, this message translates to:
  /// **'wird vorbereitet …'**
  String get receiptPreparing;

  /// No description provided for @receiptWithExpense.
  ///
  /// In de, this message translates to:
  /// **'wird mit der Ausgabe gespeichert'**
  String get receiptWithExpense;

  /// No description provided for @receiptWaiting.
  ///
  /// In de, this message translates to:
  /// **'wartet auf das Hochladen'**
  String get receiptWaiting;

  /// No description provided for @receiptRemove.
  ///
  /// In de, this message translates to:
  /// **'{name} entfernen'**
  String receiptRemove(String name);

  /// No description provided for @receiptDelete.
  ///
  /// In de, this message translates to:
  /// **'{name} löschen'**
  String receiptDelete(String name);

  /// No description provided for @receiptDeleteTitle.
  ///
  /// In de, this message translates to:
  /// **'Beleg löschen?'**
  String get receiptDeleteTitle;

  /// No description provided for @receiptDeleteConfirm.
  ///
  /// In de, this message translates to:
  /// **'Alle in der Gruppe sehen den Beleg dann nicht mehr.'**
  String get receiptDeleteConfirm;

  /// No description provided for @receiptTooLarge.
  ///
  /// In de, this message translates to:
  /// **'Die Datei ist größer als {size}.'**
  String receiptTooLarge(String size);

  /// No description provided for @receiptNotAReceipt.
  ///
  /// In de, this message translates to:
  /// **'Das ist kein Foto und kein PDF.'**
  String get receiptNotAReceipt;

  /// No description provided for @receiptRefusedTooLarge.
  ///
  /// In de, this message translates to:
  /// **'Die Datei ist zu groß für den Server.'**
  String get receiptRefusedTooLarge;

  /// No description provided for @receiptRefusedTooMany.
  ///
  /// In de, this message translates to:
  /// **'Mehr Belege gehen für diese Ausgabe nicht.'**
  String get receiptRefusedTooMany;

  /// No description provided for @receiptRefused.
  ///
  /// In de, this message translates to:
  /// **'Der Server hat den Beleg nicht angenommen.'**
  String get receiptRefused;

  /// No description provided for @receiptFileMissing.
  ///
  /// In de, this message translates to:
  /// **'Die Datei ist nicht mehr auf dem Gerät.'**
  String get receiptFileMissing;

  /// No description provided for @receiptOpenFailed.
  ///
  /// In de, this message translates to:
  /// **'Der Beleg lässt sich nicht öffnen.'**
  String get receiptOpenFailed;

  /// No description provided for @receiptNoViewer.
  ///
  /// In de, this message translates to:
  /// **'Keine App zum Anzeigen von PDFs gefunden.'**
  String get receiptNoViewer;

  /// No description provided for @receiptViewTitle.
  ///
  /// In de, this message translates to:
  /// **'Beleg'**
  String get receiptViewTitle;

  /// No description provided for @receiptOpen.
  ///
  /// In de, this message translates to:
  /// **'{name} öffnen'**
  String receiptOpen(String name);

  /// No description provided for @tabStatistics.
  ///
  /// In de, this message translates to:
  /// **'Statistik'**
  String get tabStatistics;

  /// No description provided for @statsScope.
  ///
  /// In de, this message translates to:
  /// **'Wessen Ausgaben'**
  String get statsScope;

  /// No description provided for @statsScopeGroup.
  ///
  /// In de, this message translates to:
  /// **'Ganze Gruppe'**
  String get statsScopeGroup;

  /// No description provided for @filterPeriod.
  ///
  /// In de, this message translates to:
  /// **'Zeitraum'**
  String get filterPeriod;

  /// No description provided for @periodAll.
  ///
  /// In de, this message translates to:
  /// **'Gesamter Zeitraum'**
  String get periodAll;

  /// No description provided for @periodThisMonth.
  ///
  /// In de, this message translates to:
  /// **'Dieser Monat'**
  String get periodThisMonth;

  /// No description provided for @periodLastMonth.
  ///
  /// In de, this message translates to:
  /// **'Letzter Monat'**
  String get periodLastMonth;

  /// No description provided for @periodThisYear.
  ///
  /// In de, this message translates to:
  /// **'Dieses Jahr'**
  String get periodThisYear;

  /// No description provided for @periodLastYear.
  ///
  /// In de, this message translates to:
  /// **'Letztes Jahr'**
  String get periodLastYear;

  /// No description provided for @periodLast12Months.
  ///
  /// In de, this message translates to:
  /// **'Letzte 12 Monate'**
  String get periodLast12Months;

  /// No description provided for @periodCustom.
  ///
  /// In de, this message translates to:
  /// **'Eigener Zeitraum …'**
  String get periodCustom;

  /// No description provided for @periodRange.
  ///
  /// In de, this message translates to:
  /// **'{from} – {to}'**
  String periodRange(String from, String to);

  /// No description provided for @filterCategory.
  ///
  /// In de, this message translates to:
  /// **'Kategorie'**
  String get filterCategory;

  /// No description provided for @filterCategoryAny.
  ///
  /// In de, this message translates to:
  /// **'Alle Kategorien'**
  String get filterCategoryAny;

  /// No description provided for @statsTotalGroup.
  ///
  /// In de, this message translates to:
  /// **'Ausgaben insgesamt'**
  String get statsTotalGroup;

  /// No description provided for @statsTotalMe.
  ///
  /// In de, this message translates to:
  /// **'Dein Anteil'**
  String get statsTotalMe;

  /// No description provided for @statsTotalMember.
  ///
  /// In de, this message translates to:
  /// **'Anteil von {name}'**
  String statsTotalMember(String name);

  /// No description provided for @statsPaidMe.
  ///
  /// In de, this message translates to:
  /// **'Bezahlt hast du {amount}.'**
  String statsPaidMe(String amount);

  /// No description provided for @statsPaidMember.
  ///
  /// In de, this message translates to:
  /// **'Bezahlt hat {name} {amount}.'**
  String statsPaidMember(String name, String amount);

  /// No description provided for @statsEmpty.
  ///
  /// In de, this message translates to:
  /// **'Noch keine Ausgaben. Sobald es welche gibt, siehst du hier, wohin das Geld geht.'**
  String get statsEmpty;

  /// No description provided for @statsNoneMatch.
  ///
  /// In de, this message translates to:
  /// **'Keine Ausgaben dafür. Wähle einen anderen Zeitraum oder eine andere Kategorie.'**
  String get statsNoneMatch;

  /// No description provided for @statsCategoriesTitle.
  ///
  /// In de, this message translates to:
  /// **'Nach Kategorie'**
  String get statsCategoriesTitle;

  /// No description provided for @statsMonthsTitle.
  ///
  /// In de, this message translates to:
  /// **'Nach Monat'**
  String get statsMonthsTitle;

  /// No description provided for @statsMembersTitle.
  ///
  /// In de, this message translates to:
  /// **'Nach Person'**
  String get statsMembersTitle;

  /// No description provided for @statsMembersHint.
  ///
  /// In de, this message translates to:
  /// **'Was jede Person bezahlt hat und wie groß ihr Anteil ist.'**
  String get statsMembersHint;

  /// No description provided for @statsPaid.
  ///
  /// In de, this message translates to:
  /// **'bezahlt'**
  String get statsPaid;

  /// No description provided for @statsShare.
  ///
  /// In de, this message translates to:
  /// **'Anteil'**
  String get statsShare;

  /// No description provided for @statsMonthAmount.
  ///
  /// In de, this message translates to:
  /// **'{month}: {amount}'**
  String statsMonthAmount(String month, String amount);

  /// No description provided for @receiptUnreadable.
  ///
  /// In de, this message translates to:
  /// **'Die Datei lässt sich nicht lesen.'**
  String get receiptUnreadable;

  /// No description provided for @pushChannelName.
  ///
  /// In de, this message translates to:
  /// **'Gruppenaktivität'**
  String get pushChannelName;

  /// No description provided for @pushSummaryOne.
  ///
  /// In de, this message translates to:
  /// **'1 Neuigkeit'**
  String get pushSummaryOne;

  /// A group's bundled notifications; Android fills in {count}.
  ///
  /// In de, this message translates to:
  /// **'{count} Neuigkeiten'**
  String pushSummaryOther(String count);

  /// No description provided for @pushSomeone.
  ///
  /// In de, this message translates to:
  /// **'Jemand'**
  String get pushSomeone;

  /// No description provided for @pushExpenseCreatedBy.
  ///
  /// In de, this message translates to:
  /// **'{name} hat „{title}“ eingetragen: {amount}'**
  String pushExpenseCreatedBy(String name, String title, String amount);

  /// No description provided for @pushExpenseCreated.
  ///
  /// In de, this message translates to:
  /// **'Neue Ausgabe „{title}“: {amount}'**
  String pushExpenseCreated(String title, String amount);

  /// No description provided for @pushExpenseChanged.
  ///
  /// In de, this message translates to:
  /// **'Ausgabe „{title}“ geändert: {amount}'**
  String pushExpenseChanged(String title, String amount);

  /// No description provided for @pushExpenseDeleted.
  ///
  /// In de, this message translates to:
  /// **'Ausgabe „{title}“ gelöscht: {amount}'**
  String pushExpenseDeleted(String title, String amount);

  /// No description provided for @pushPaymentCreated.
  ///
  /// In de, this message translates to:
  /// **'Neue Zahlung von {from} an {to}: {amount}'**
  String pushPaymentCreated(String from, String to, String amount);

  /// No description provided for @pushPaymentChanged.
  ///
  /// In de, this message translates to:
  /// **'Zahlung von {from} an {to} geändert: {amount}'**
  String pushPaymentChanged(String from, String to, String amount);

  /// No description provided for @pushPaymentDeleted.
  ///
  /// In de, this message translates to:
  /// **'Zahlung von {from} an {to} gelöscht: {amount}'**
  String pushPaymentDeleted(String from, String to, String amount);

  /// No description provided for @pushPaymentCreatedToYou.
  ///
  /// In de, this message translates to:
  /// **'Neue Zahlung von {from} an dich: {amount}'**
  String pushPaymentCreatedToYou(String from, String amount);

  /// No description provided for @pushPaymentChangedToYou.
  ///
  /// In de, this message translates to:
  /// **'Zahlung von {from} an dich geändert: {amount}'**
  String pushPaymentChangedToYou(String from, String amount);

  /// No description provided for @pushPaymentDeletedToYou.
  ///
  /// In de, this message translates to:
  /// **'Zahlung von {from} an dich gelöscht: {amount}'**
  String pushPaymentDeletedToYou(String from, String amount);

  /// No description provided for @pushPaymentCreatedFromYou.
  ///
  /// In de, this message translates to:
  /// **'Neue Zahlung von dir an {to}: {amount}'**
  String pushPaymentCreatedFromYou(String to, String amount);

  /// No description provided for @pushPaymentChangedFromYou.
  ///
  /// In de, this message translates to:
  /// **'Zahlung von dir an {to} geändert: {amount}'**
  String pushPaymentChangedFromYou(String to, String amount);

  /// No description provided for @pushPaymentDeletedFromYou.
  ///
  /// In de, this message translates to:
  /// **'Zahlung von dir an {to} gelöscht: {amount}'**
  String pushPaymentDeletedFromYou(String to, String amount);

  /// No description provided for @pushExpenseCreatedUnknown.
  ///
  /// In de, this message translates to:
  /// **'Neue Ausgabe'**
  String get pushExpenseCreatedUnknown;

  /// No description provided for @pushExpenseChangedUnknown.
  ///
  /// In de, this message translates to:
  /// **'Eine Ausgabe wurde geändert'**
  String get pushExpenseChangedUnknown;

  /// No description provided for @pushExpenseDeletedUnknown.
  ///
  /// In de, this message translates to:
  /// **'Eine Ausgabe wurde gelöscht'**
  String get pushExpenseDeletedUnknown;

  /// No description provided for @pushPaymentCreatedUnknown.
  ///
  /// In de, this message translates to:
  /// **'Neue Zahlung'**
  String get pushPaymentCreatedUnknown;

  /// No description provided for @pushPaymentChangedUnknown.
  ///
  /// In de, this message translates to:
  /// **'Eine Zahlung wurde geändert'**
  String get pushPaymentChangedUnknown;

  /// No description provided for @pushPaymentDeletedUnknown.
  ///
  /// In de, this message translates to:
  /// **'Eine Zahlung wurde gelöscht'**
  String get pushPaymentDeletedUnknown;

  /// No description provided for @pushMemberJoined.
  ///
  /// In de, this message translates to:
  /// **'{name} ist der Gruppe beigetreten'**
  String pushMemberJoined(String name);

  /// No description provided for @pushReminder.
  ///
  /// In de, this message translates to:
  /// **'{name} bittet dich um Ausgleich'**
  String pushReminder(String name);

  /// No description provided for @pushReminderOwes.
  ///
  /// In de, this message translates to:
  /// **'{name} bittet dich um Ausgleich: {payments}'**
  String pushReminderOwes(String name, String payments);

  /// No description provided for @pushReminderPayment.
  ///
  /// In de, this message translates to:
  /// **'{amount} an {to}'**
  String pushReminderPayment(String amount, String to);

  /// No description provided for @notificationsTitle.
  ///
  /// In de, this message translates to:
  /// **'Benachrichtigungen'**
  String get notificationsTitle;

  /// No description provided for @notificationsHint.
  ///
  /// In de, this message translates to:
  /// **'Gilt für dieses Gerät. Du wirst nur über das informiert, was dich betrifft, nie über deine eigenen Änderungen.'**
  String get notificationsHint;

  /// No description provided for @notifyAll.
  ///
  /// In de, this message translates to:
  /// **'Alle Benachrichtigungen'**
  String get notifyAll;

  /// No description provided for @notifyNewExpenses.
  ///
  /// In de, this message translates to:
  /// **'Neue Ausgaben'**
  String get notifyNewExpenses;

  /// No description provided for @notifyChangedExpenses.
  ///
  /// In de, this message translates to:
  /// **'Geänderte oder gelöschte Ausgaben'**
  String get notifyChangedExpenses;

  /// No description provided for @notifyPayments.
  ///
  /// In de, this message translates to:
  /// **'Zahlungen'**
  String get notifyPayments;

  /// No description provided for @notifyNewMembers.
  ///
  /// In de, this message translates to:
  /// **'Neue Mitglieder'**
  String get notifyNewMembers;

  /// No description provided for @notifyPaymentReminders.
  ///
  /// In de, this message translates to:
  /// **'Zahlungserinnerungen'**
  String get notifyPaymentReminders;

  /// No description provided for @notificationsUnavailableBuild.
  ///
  /// In de, this message translates to:
  /// **'Diese Version der App empfängt keine Benachrichtigungen.'**
  String get notificationsUnavailableBuild;

  /// No description provided for @notificationsUnavailableServices.
  ///
  /// In de, this message translates to:
  /// **'Benachrichtigungen brauchen die Google-Play-Dienste. Die fehlen auf diesem Gerät.'**
  String get notificationsUnavailableServices;

  /// No description provided for @notificationsUnavailableDistributor.
  ///
  /// In de, this message translates to:
  /// **'Benachrichtigungen brauchen eine Zustell-App wie ntfy. Installiere eine und komm zurück.'**
  String get notificationsUnavailableDistributor;

  /// No description provided for @notificationsFindService.
  ///
  /// In de, this message translates to:
  /// **'App finden'**
  String get notificationsFindService;

  /// No description provided for @googlePushTitle.
  ///
  /// In de, this message translates to:
  /// **'Benachrichtigungen über Google?'**
  String get googlePushTitle;

  /// No description provided for @googlePushBody.
  ///
  /// In de, this message translates to:
  /// **'Auf diesem Gerät ist keine Zustell-App wie ntfy installiert. Schplitt kann Benachrichtigungen stattdessen über die Google-Dienste des Geräts empfangen.\n\nGoogle erfährt dann, dass und wann eine Nachricht kommt, aber nicht, was darin steht. Du kannst das jederzeit unter „Konto“ ändern.'**
  String get googlePushBody;

  /// No description provided for @googlePushBodyInstead.
  ///
  /// In de, this message translates to:
  /// **'Schplitt empfängt Benachrichtigungen dann über die Google-Dienste des Geräts statt über eine Zustell-App wie ntfy.\n\nGoogle erfährt dann, dass und wann eine Nachricht kommt, aber nicht, was darin steht. Du kannst das jederzeit unter „Konto“ ändern.'**
  String get googlePushBodyInstead;

  /// No description provided for @googlePushDecline.
  ///
  /// In de, this message translates to:
  /// **'Nicht jetzt'**
  String get googlePushDecline;

  /// No description provided for @googlePushUse.
  ///
  /// In de, this message translates to:
  /// **'Google-Dienste nutzen'**
  String get googlePushUse;

  /// No description provided for @notificationsGoogleOffer.
  ///
  /// In de, this message translates to:
  /// **'Oder empfange sie über die Google-Dienste dieses Geräts.'**
  String get notificationsGoogleOffer;

  /// No description provided for @notificationsGoogleUse.
  ///
  /// In de, this message translates to:
  /// **'Nutzen'**
  String get notificationsGoogleUse;

  /// No description provided for @notificationsGoogleName.
  ///
  /// In de, this message translates to:
  /// **'Google-Dienste'**
  String get notificationsGoogleName;

  /// No description provided for @notificationsGoogleStop.
  ///
  /// In de, this message translates to:
  /// **'Nicht mehr nutzen'**
  String get notificationsGoogleStop;

  /// No description provided for @notificationsService.
  ///
  /// In de, this message translates to:
  /// **'Zugestellt von'**
  String get notificationsService;

  /// No description provided for @notificationsServiceNone.
  ///
  /// In de, this message translates to:
  /// **'Keine Zustell-App gewählt'**
  String get notificationsServiceNone;

  /// No description provided for @notificationsServiceTitle.
  ///
  /// In de, this message translates to:
  /// **'Benachrichtigungen zustellen über'**
  String get notificationsServiceTitle;

  /// No description provided for @notificationsServiceChoose.
  ///
  /// In de, this message translates to:
  /// **'Auswählen'**
  String get notificationsServiceChoose;

  /// No description provided for @notificationsServiceChange.
  ///
  /// In de, this message translates to:
  /// **'Ändern'**
  String get notificationsServiceChange;

  /// No description provided for @notificationsServerOff.
  ///
  /// In de, this message translates to:
  /// **'Dieser Server sendet keine Benachrichtigungen an diese App.'**
  String get notificationsServerOff;

  /// No description provided for @notificationsAsk.
  ///
  /// In de, this message translates to:
  /// **'Schplitt darf noch keine Benachrichtigungen zeigen.'**
  String get notificationsAsk;

  /// No description provided for @notificationsBlocked.
  ///
  /// In de, this message translates to:
  /// **'Benachrichtigungen für Schplitt sind in den Geräteeinstellungen aus.'**
  String get notificationsBlocked;

  /// No description provided for @notificationsAllow.
  ///
  /// In de, this message translates to:
  /// **'Erlauben'**
  String get notificationsAllow;

  /// No description provided for @notificationsOpenSettings.
  ///
  /// In de, this message translates to:
  /// **'Einstellungen öffnen'**
  String get notificationsOpenSettings;

  /// No description provided for @notificationsNotRegistered.
  ///
  /// In de, this message translates to:
  /// **'Dieses Gerät ist beim Server noch nicht angemeldet. Das passiert beim nächsten Abgleich.'**
  String get notificationsNotRegistered;

  /// No description provided for @groupMuteTitle.
  ///
  /// In de, this message translates to:
  /// **'Stummschalten'**
  String get groupMuteTitle;

  /// No description provided for @groupMuteHint.
  ///
  /// In de, this message translates to:
  /// **'Keine Benachrichtigungen aus dieser Gruppe, auf all deinen Geräten. Gilt nur für dich.'**
  String get groupMuteHint;

  /// No description provided for @categoriesTitle.
  ///
  /// In de, this message translates to:
  /// **'Kategorien'**
  String get categoriesTitle;

  /// No description provided for @categoriesHint.
  ///
  /// In de, this message translates to:
  /// **'Die üblichen Kategorien hat jede Gruppe. Ergänzt eigene, etwa „Skipass“, und löscht, was ihr nicht braucht.'**
  String get categoriesHint;

  /// No description provided for @categoriesNone.
  ///
  /// In de, this message translates to:
  /// **'Die Gruppe hat keine Kategorien.'**
  String get categoriesNone;

  /// No description provided for @categoriesRightsHint.
  ///
  /// In de, this message translates to:
  /// **'Eigene Kategorien umbenennen und löschen dürfen Admins und wer sie angelegt hat, übliche löschen und wiederherstellen nur Admins. Alle dürfen es, wenn Mitglieder alle Einträge bearbeiten dürfen.'**
  String get categoriesRightsHint;

  /// No description provided for @categoryAdd.
  ///
  /// In de, this message translates to:
  /// **'Neue Kategorie'**
  String get categoryAdd;

  /// No description provided for @categoryAddTitle.
  ///
  /// In de, this message translates to:
  /// **'Kategorie hinzufügen'**
  String get categoryAddTitle;

  /// No description provided for @categoryAddSubmit.
  ///
  /// In de, this message translates to:
  /// **'Hinzufügen'**
  String get categoryAddSubmit;

  /// No description provided for @categoryRenameTitle.
  ///
  /// In de, this message translates to:
  /// **'Kategorie bearbeiten'**
  String get categoryRenameTitle;

  /// No description provided for @categoryNameInvalid.
  ///
  /// In de, this message translates to:
  /// **'Der Name braucht 1 bis 50 Zeichen.'**
  String get categoryNameInvalid;

  /// No description provided for @categoryNameTaken.
  ///
  /// In de, this message translates to:
  /// **'Die Gruppe hat schon eine Kategorie mit diesem Namen.'**
  String get categoryNameTaken;

  /// No description provided for @categoryActions.
  ///
  /// In de, this message translates to:
  /// **'Aktionen für {name}'**
  String categoryActions(String name);

  /// No description provided for @categoryRename.
  ///
  /// In de, this message translates to:
  /// **'Bearbeiten'**
  String get categoryRename;

  /// No description provided for @categoryDeleteTitle.
  ///
  /// In de, this message translates to:
  /// **'„{name}“ löschen?'**
  String categoryDeleteTitle(String name);

  /// No description provided for @categoryDeleteQuestion.
  ///
  /// In de, this message translates to:
  /// **'Ihre Ausgaben verlieren die Kategorie. Das lässt sich nicht rückgängig machen.'**
  String get categoryDeleteQuestion;

  /// No description provided for @categoryDeleteBuiltInQuestion.
  ///
  /// In de, this message translates to:
  /// **'Ihre Ausgaben verlieren die Kategorie. Du kannst sie wiederherstellen, diese Ausgaben bleiben aber ohne Kategorie.'**
  String get categoryDeleteBuiltInQuestion;

  /// No description provided for @categoriesDeletedTitle.
  ///
  /// In de, this message translates to:
  /// **'Gelöschte Kategorien'**
  String get categoriesDeletedTitle;

  /// No description provided for @categoryRestore.
  ///
  /// In de, this message translates to:
  /// **'Wiederherstellen'**
  String get categoryRestore;

  /// No description provided for @categoryIcon.
  ///
  /// In de, this message translates to:
  /// **'Icon'**
  String get categoryIcon;

  /// No description provided for @categoryIconName.
  ///
  /// In de, this message translates to:
  /// **'{icon, select, basket{Einkaufskorb} restaurant{Besteck} bus{Bus} bed{Bett} ticket{Ticket} bag{Einkaufstüte} home{Haus} key{Schlüssel} bolt{Blitz} health{Gesundheit} gift{Geschenk} fuel{Tankstelle} car{Auto} parking{Parken} plane{Flugzeug} train{Zug} bike{Fahrrad} coffee{Kaffee} drinks{Getränke} ski{Ski} beach{Strand} sport{Sport} music{Musik} culture{Kultur} pet{Haustier} child{Kind} education{Bildung} phone{Handy} wifi{Internet} tools{Werkzeug} cleaning{Putzen} clothes{Kleidung} haircut{Friseur} pharmacy{Apotheke} donation{Spende} insurance{Versicherung} camera{Kamera} game{Spiele} film{Film} other{Etikett}}'**
  String categoryIconName(String icon);

  /// No description provided for @categoryRestoreName.
  ///
  /// In de, this message translates to:
  /// **'{name} wiederherstellen'**
  String categoryRestoreName(String name);

  /// No description provided for @exportTitle.
  ///
  /// In de, this message translates to:
  /// **'Exportieren'**
  String get exportTitle;

  /// No description provided for @exportHint.
  ///
  /// In de, this message translates to:
  /// **'Alle Ausgaben und Zahlungen als Tabelle für Excel oder LibreOffice oder als PDF-Bericht mit Salden. Auch offline.'**
  String get exportHint;

  /// No description provided for @exportCsv.
  ///
  /// In de, this message translates to:
  /// **'Tabelle (CSV)'**
  String get exportCsv;

  /// No description provided for @exportReport.
  ///
  /// In de, this message translates to:
  /// **'Bericht (PDF)'**
  String get exportReport;

  /// No description provided for @exportFailed.
  ///
  /// In de, this message translates to:
  /// **'Der Export hat nicht geklappt.'**
  String get exportFailed;

  /// No description provided for @exportTypeExpense.
  ///
  /// In de, this message translates to:
  /// **'Ausgabe'**
  String get exportTypeExpense;

  /// No description provided for @exportRowBalance.
  ///
  /// In de, this message translates to:
  /// **'Saldo'**
  String get exportRowBalance;

  /// No description provided for @exportColumnDate.
  ///
  /// In de, this message translates to:
  /// **'Datum'**
  String get exportColumnDate;

  /// No description provided for @exportColumnType.
  ///
  /// In de, this message translates to:
  /// **'Art'**
  String get exportColumnType;

  /// No description provided for @exportColumnDescription.
  ///
  /// In de, this message translates to:
  /// **'Beschreibung'**
  String get exportColumnDescription;

  /// No description provided for @exportColumnCategory.
  ///
  /// In de, this message translates to:
  /// **'Kategorie'**
  String get exportColumnCategory;

  /// No description provided for @exportColumnPaidBy.
  ///
  /// In de, this message translates to:
  /// **'Bezahlt von'**
  String get exportColumnPaidBy;

  /// No description provided for @exportColumnAmount.
  ///
  /// In de, this message translates to:
  /// **'Betrag'**
  String get exportColumnAmount;

  /// No description provided for @exportColumnCurrency.
  ///
  /// In de, this message translates to:
  /// **'Währung'**
  String get exportColumnCurrency;

  /// No description provided for @exportColumnRate.
  ///
  /// In de, this message translates to:
  /// **'Kurs'**
  String get exportColumnRate;

  /// No description provided for @exportColumnBaseAmount.
  ///
  /// In de, this message translates to:
  /// **'Betrag in {currency}'**
  String exportColumnBaseAmount(String currency);

  /// No description provided for @exportColumnNote.
  ///
  /// In de, this message translates to:
  /// **'Notiz'**
  String get exportColumnNote;

  /// No description provided for @reportTitle.
  ///
  /// In de, this message translates to:
  /// **'Bericht'**
  String get reportTitle;

  /// No description provided for @reportCreated.
  ///
  /// In de, this message translates to:
  /// **'Erstellt am {date}'**
  String reportCreated(String date);

  /// No description provided for @reportPeriod.
  ///
  /// In de, this message translates to:
  /// **'{from} bis {to}'**
  String reportPeriod(String from, String to);

  /// No description provided for @reportEntries.
  ///
  /// In de, this message translates to:
  /// **'Ausgaben und Zahlungen'**
  String get reportEntries;

  /// No description provided for @reportNoEntries.
  ///
  /// In de, this message translates to:
  /// **'Die Gruppe hat noch keine Einträge.'**
  String get reportNoEntries;

  /// No description provided for @reportPage.
  ///
  /// In de, this message translates to:
  /// **'Seite {page} von {pages}'**
  String reportPage(int page, int pages);

  /// No description provided for @tabActivity.
  ///
  /// In de, this message translates to:
  /// **'Verlauf'**
  String get tabActivity;

  /// No description provided for @activityEmpty.
  ///
  /// In de, this message translates to:
  /// **'Noch keine Änderungen. Ab jetzt steht hier, wer was geändert hat.'**
  String get activityEmpty;

  /// No description provided for @activityLoadMore.
  ///
  /// In de, this message translates to:
  /// **'Ältere laden'**
  String get activityLoadMore;

  /// No description provided for @activityBy.
  ///
  /// In de, this message translates to:
  /// **'von {name}'**
  String activityBy(String name);

  /// No description provided for @activityByYou.
  ///
  /// In de, this message translates to:
  /// **'von dir'**
  String get activityByYou;

  /// Who made a change, and the AI app or key they made it through.
  ///
  /// In de, this message translates to:
  /// **'{by} über {agent}'**
  String activityVia(String by, String agent);

  /// No description provided for @activityViaKey.
  ///
  /// In de, this message translates to:
  /// **'einen KI-Schlüssel'**
  String get activityViaKey;

  /// No description provided for @activityQuoted.
  ///
  /// In de, this message translates to:
  /// **'„{text}“'**
  String activityQuoted(String text);

  /// No description provided for @activityYes.
  ///
  /// In de, this message translates to:
  /// **'ja'**
  String get activityYes;

  /// No description provided for @activityNo.
  ///
  /// In de, this message translates to:
  /// **'nein'**
  String get activityNo;

  /// No description provided for @activityValueNone.
  ///
  /// In de, this message translates to:
  /// **'keine'**
  String get activityValueNone;

  /// No description provided for @activityRoleMember.
  ///
  /// In de, this message translates to:
  /// **'Mitglied'**
  String get activityRoleMember;

  /// No description provided for @activityAmountConverted.
  ///
  /// In de, this message translates to:
  /// **'{amount} ({base})'**
  String activityAmountConverted(String amount, String base);

  /// No description provided for @activityExpenseSummary.
  ///
  /// In de, this message translates to:
  /// **'{amount}, bezahlt von {payers}'**
  String activityExpenseSummary(String amount, String payers);

  /// No description provided for @activityGroupCreated.
  ///
  /// In de, this message translates to:
  /// **'Gruppe angelegt'**
  String get activityGroupCreated;

  /// No description provided for @activityGroupChanged.
  ///
  /// In de, this message translates to:
  /// **'Einstellungen geändert'**
  String get activityGroupChanged;

  /// No description provided for @activityMemberAdded.
  ///
  /// In de, this message translates to:
  /// **'Person ohne Konto hinzugefügt: {name}'**
  String activityMemberAdded(String name);

  /// No description provided for @activityMemberJoined.
  ///
  /// In de, this message translates to:
  /// **'Beigetreten: {name}'**
  String activityMemberJoined(String name);

  /// No description provided for @activityMemberClaimed.
  ///
  /// In de, this message translates to:
  /// **'{placeholder} übernommen von {name}'**
  String activityMemberClaimed(String placeholder, String name);

  /// No description provided for @activityMemberLeft.
  ///
  /// In de, this message translates to:
  /// **'Ausgetreten: {name}'**
  String activityMemberLeft(String name);

  /// No description provided for @activityMemberRemoved.
  ///
  /// In de, this message translates to:
  /// **'Entfernt: {name}'**
  String activityMemberRemoved(String name);

  /// No description provided for @activityMemberAccountDeleted.
  ///
  /// In de, this message translates to:
  /// **'Konto gelöscht: {name} bleibt als Person ohne Konto'**
  String activityMemberAccountDeleted(String name);

  /// No description provided for @activityMemberChanged.
  ///
  /// In de, this message translates to:
  /// **'Mitglied geändert: {name}'**
  String activityMemberChanged(String name);

  /// No description provided for @activityCategoryCreated.
  ///
  /// In de, this message translates to:
  /// **'Kategorie angelegt: {name}'**
  String activityCategoryCreated(String name);

  /// No description provided for @activityCategoryChanged.
  ///
  /// In de, this message translates to:
  /// **'Kategorie umbenannt: {name}'**
  String activityCategoryChanged(String name);

  /// No description provided for @activityCategoryRestored.
  ///
  /// In de, this message translates to:
  /// **'Kategorie wiederhergestellt: {name}'**
  String activityCategoryRestored(String name);

  /// No description provided for @activityCategoryDeleted.
  ///
  /// In de, this message translates to:
  /// **'Kategorie gelöscht: {name}'**
  String activityCategoryDeleted(String name);

  /// No description provided for @activityExpenseCreated.
  ///
  /// In de, this message translates to:
  /// **'Ausgabe erfasst: {title}'**
  String activityExpenseCreated(String title);

  /// No description provided for @activityExpenseChanged.
  ///
  /// In de, this message translates to:
  /// **'Ausgabe geändert: {title}'**
  String activityExpenseChanged(String title);

  /// No description provided for @activityExpenseDeleted.
  ///
  /// In de, this message translates to:
  /// **'Ausgabe gelöscht: {title}'**
  String activityExpenseDeleted(String title);

  /// No description provided for @activityPaymentCreated.
  ///
  /// In de, this message translates to:
  /// **'Zahlung erfasst: {from} an {to}'**
  String activityPaymentCreated(String from, String to);

  /// No description provided for @activityPaymentChanged.
  ///
  /// In de, this message translates to:
  /// **'Zahlung geändert: {from} an {to}'**
  String activityPaymentChanged(String from, String to);

  /// No description provided for @activityPaymentDeleted.
  ///
  /// In de, this message translates to:
  /// **'Zahlung gelöscht: {from} an {to}'**
  String activityPaymentDeleted(String from, String to);

  /// No description provided for @activityFieldName.
  ///
  /// In de, this message translates to:
  /// **'Name'**
  String get activityFieldName;

  /// No description provided for @activityFieldBaseCurrency.
  ///
  /// In de, this message translates to:
  /// **'Basiswährung'**
  String get activityFieldBaseCurrency;

  /// No description provided for @activityFieldRole.
  ///
  /// In de, this message translates to:
  /// **'Rolle'**
  String get activityFieldRole;

  /// No description provided for @activityFieldTitle.
  ///
  /// In de, this message translates to:
  /// **'Titel'**
  String get activityFieldTitle;

  /// No description provided for @activityFieldCategory.
  ///
  /// In de, this message translates to:
  /// **'Kategorie'**
  String get activityFieldCategory;

  /// No description provided for @activityFieldDate.
  ///
  /// In de, this message translates to:
  /// **'Datum'**
  String get activityFieldDate;

  /// No description provided for @activityFieldAmount.
  ///
  /// In de, this message translates to:
  /// **'Betrag'**
  String get activityFieldAmount;

  /// No description provided for @activityFieldPayers.
  ///
  /// In de, this message translates to:
  /// **'Bezahlt von'**
  String get activityFieldPayers;

  /// No description provided for @activityFieldShares.
  ///
  /// In de, this message translates to:
  /// **'Aufgeteilt auf'**
  String get activityFieldShares;

  /// No description provided for @activityFieldNote.
  ///
  /// In de, this message translates to:
  /// **'Notiz'**
  String get activityFieldNote;

  /// No description provided for @activityFieldFrom.
  ///
  /// In de, this message translates to:
  /// **'Von'**
  String get activityFieldFrom;

  /// No description provided for @activityFieldTo.
  ///
  /// In de, this message translates to:
  /// **'An'**
  String get activityFieldTo;

  /// No description provided for @reminderSend.
  ///
  /// In de, this message translates to:
  /// **'Erinnern'**
  String get reminderSend;

  /// No description provided for @reminderSendLabel.
  ///
  /// In de, this message translates to:
  /// **'{name} an {amount} erinnern'**
  String reminderSendLabel(String name, String amount);

  /// No description provided for @reminderSentMinutesAgo.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{Erinnert vor 1 Minute} other{Erinnert vor {count} Minuten}}'**
  String reminderSentMinutesAgo(int count);

  /// No description provided for @reminderSentHoursAgo.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{Erinnert vor 1 Stunde} other{Erinnert vor {count} Stunden}}'**
  String reminderSentHoursAgo(int count);

  /// No description provided for @reminderAskAll.
  ///
  /// In de, this message translates to:
  /// **'Alle um Ausgleich bitten'**
  String get reminderAskAll;

  /// No description provided for @reminderAskAllHint.
  ///
  /// In de, this message translates to:
  /// **'Alle mit Konto, die laut Abrechnung zahlen, bekommen eine Benachrichtigung, höchstens einmal am Tag.'**
  String get reminderAskAllHint;

  /// No description provided for @reminderAllReminded.
  ///
  /// In de, this message translates to:
  /// **'Du hast in den letzten 24 Stunden alle erinnert.'**
  String get reminderAllReminded;

  /// No description provided for @reminderSent.
  ///
  /// In de, this message translates to:
  /// **'Erinnerung an {names} gesendet.'**
  String reminderSent(String names);

  /// No description provided for @reminderOffline.
  ///
  /// In de, this message translates to:
  /// **'Erinnern geht nur online.'**
  String get reminderOffline;

  /// No description provided for @errorRemindedRecently.
  ///
  /// In de, this message translates to:
  /// **'Du hast diese Person in den letzten 24 Stunden schon erinnert.'**
  String get errorRemindedRecently;

  /// No description provided for @errorNothingOwed.
  ///
  /// In de, this message translates to:
  /// **'Laut Abrechnung schuldet niemand etwas.'**
  String get errorNothingOwed;

  /// No description provided for @errorNotRemindable.
  ///
  /// In de, this message translates to:
  /// **'Diese Person kann nicht erinnert werden.'**
  String get errorNotRemindable;

  /// No description provided for @guestNameTitle.
  ///
  /// In de, this message translates to:
  /// **'Dein Name auf diesem Gerät'**
  String get guestNameTitle;

  /// No description provided for @guestNameDescription.
  ///
  /// In de, this message translates to:
  /// **'Dein Name in Gruppen auf diesem Gerät. Lädst du eine hoch, gilt dort der Name deines Kontos.'**
  String get guestNameDescription;

  /// No description provided for @guestNameDefault.
  ///
  /// In de, this message translates to:
  /// **'Ich'**
  String get guestNameDefault;

  /// No description provided for @guestModeHint.
  ///
  /// In de, this message translates to:
  /// **'Kein Server? Leg Gruppen nur auf diesem Gerät an und lade sie später hoch.'**
  String get guestModeHint;

  /// No description provided for @guestModeStart.
  ///
  /// In de, this message translates to:
  /// **'Ohne Konto nutzen'**
  String get guestModeStart;

  /// No description provided for @groupCreateLocalDescription.
  ///
  /// In de, this message translates to:
  /// **'Die Gruppe bleibt auf diesem Gerät. Alle anderen trägst du als Personen ohne Konto ein.'**
  String get groupCreateLocalDescription;

  /// No description provided for @groupsEmptyGuest.
  ///
  /// In de, this message translates to:
  /// **'Noch keine Gruppen auf diesem Gerät. Leg eine an.'**
  String get groupsEmptyGuest;

  /// No description provided for @guestBannerTitle.
  ///
  /// In de, this message translates to:
  /// **'Nicht angemeldet'**
  String get guestBannerTitle;

  /// No description provided for @guestBannerHint.
  ///
  /// In de, this message translates to:
  /// **'Du siehst nur Gruppen auf diesem Gerät.'**
  String get guestBannerHint;

  /// No description provided for @localGroupTitle.
  ///
  /// In de, this message translates to:
  /// **'Nur auf diesem Gerät'**
  String get localGroupTitle;

  /// No description provided for @localGroupUploadHint.
  ///
  /// In de, this message translates to:
  /// **'Lade die Gruppe hoch, um andere einzuladen und mehrere Geräte zu nutzen.'**
  String get localGroupUploadHint;

  /// No description provided for @localGroupSignInHint.
  ///
  /// In de, this message translates to:
  /// **'Melde dich an, um die Gruppe hochzuladen und andere einzuladen.'**
  String get localGroupSignInHint;

  /// No description provided for @activityLocal.
  ///
  /// In de, this message translates to:
  /// **'Den Verlauf führt der Server. Er beginnt mit dem Hochladen der Gruppe.'**
  String get activityLocal;

  /// No description provided for @uploadTitle.
  ///
  /// In de, this message translates to:
  /// **'Gruppen hochladen?'**
  String get uploadTitle;

  /// No description provided for @uploadDescription.
  ///
  /// In de, this message translates to:
  /// **'Diese Gruppen sind nur auf diesem Gerät. Hochgeladene gehören dann deinem Konto, die anderen bleiben hier.'**
  String get uploadDescription;

  /// No description provided for @uploadLater.
  ///
  /// In de, this message translates to:
  /// **'Später'**
  String get uploadLater;

  /// No description provided for @uploadSubmit.
  ///
  /// In de, this message translates to:
  /// **'Hochladen'**
  String get uploadSubmit;

  /// No description provided for @uploadDone.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{Gruppe hochgeladen.} other{{count} Gruppen hochgeladen.}}'**
  String uploadDone(int count);

  /// No description provided for @uploadFailed.
  ///
  /// In de, this message translates to:
  /// **'Nicht hochgeladen: {names}. {reason}'**
  String uploadFailed(String names, String reason);

  /// No description provided for @uploadIdTaken.
  ///
  /// In de, this message translates to:
  /// **'Der Server kennt die Gruppe schon von einem anderen Konto.'**
  String get uploadIdTaken;

  /// No description provided for @guestAccountHint.
  ///
  /// In de, this message translates to:
  /// **'Mit einem Konto auf einem Schplitt-Server teilst du Gruppen und nutzt mehrere Geräte. Gruppen auf diesem Gerät bleiben erhalten.'**
  String get guestAccountHint;

  /// No description provided for @guestConnect.
  ///
  /// In de, this message translates to:
  /// **'Mit Server verbinden'**
  String get guestConnect;

  /// No description provided for @guestModeContinue.
  ///
  /// In de, this message translates to:
  /// **'Ohne Anmeldung weiter'**
  String get guestModeContinue;

  /// No description provided for @groupSignedOut.
  ///
  /// In de, this message translates to:
  /// **'Melde dich an, um diese Gruppe zu sehen.'**
  String get groupSignedOut;

  /// No description provided for @legalLinks.
  ///
  /// In de, this message translates to:
  /// **'Rechtliches'**
  String get legalLinks;

  /// No description provided for @privacyPolicy.
  ///
  /// In de, this message translates to:
  /// **'Datenschutz'**
  String get privacyPolicy;

  /// No description provided for @legalNotice.
  ///
  /// In de, this message translates to:
  /// **'Impressum'**
  String get legalNotice;

  /// No description provided for @linkOpenFailed.
  ///
  /// In de, this message translates to:
  /// **'Die Seite lässt sich nicht öffnen.'**
  String get linkOpenFailed;

  /// No description provided for @accountPendingTitle.
  ///
  /// In de, this message translates to:
  /// **'Dein Konto wartet auf Freigabe'**
  String get accountPendingTitle;

  /// No description provided for @accountPendingText.
  ///
  /// In de, this message translates to:
  /// **'Die Person, die diesen Server betreibt, weiß Bescheid und sieht sich dein Konto bald an. Du bekommst eine Mail, sobald es losgehen kann.'**
  String get accountPendingText;

  /// No description provided for @accountPendingCheck.
  ///
  /// In de, this message translates to:
  /// **'Erneut prüfen'**
  String get accountPendingCheck;

  /// No description provided for @errorAccountPending.
  ///
  /// In de, this message translates to:
  /// **'Dein Konto wartet noch auf Freigabe.'**
  String get errorAccountPending;

  /// No description provided for @payeeTitle.
  ///
  /// In de, this message translates to:
  /// **'Zahlungsinfos'**
  String get payeeTitle;

  /// No description provided for @payeeHint.
  ///
  /// In de, this message translates to:
  /// **'Wer dir in einer Gruppe Geld schuldet, sieht diese Angaben neben der vorgeschlagenen Zahlung. Alles ist freiwillig; Schplitt überweist selbst kein Geld.'**
  String get payeeHint;

  /// No description provided for @payeeNone.
  ///
  /// In de, this message translates to:
  /// **'Noch nichts hinterlegt'**
  String get payeeNone;

  /// No description provided for @payeePaypal.
  ///
  /// In de, this message translates to:
  /// **'PayPal.Me-Name'**
  String get payeePaypal;

  /// No description provided for @payeePaypalHint.
  ///
  /// In de, this message translates to:
  /// **'Dein Name oder dein eigener paypal.me-Link.'**
  String get payeePaypalHint;

  /// No description provided for @payeePaypalInvalid.
  ///
  /// In de, this message translates to:
  /// **'Gib deinen PayPal.Me-Namen aus Buchstaben und Ziffern oder deinen paypal.me-Link ein.'**
  String get payeePaypalInvalid;

  /// No description provided for @payeePaypalCheck.
  ///
  /// In de, this message translates to:
  /// **'Link einmal prüfen'**
  String get payeePaypalCheck;

  /// No description provided for @payeeIban.
  ///
  /// In de, this message translates to:
  /// **'IBAN'**
  String get payeeIban;

  /// No description provided for @payeeIbanInvalid.
  ///
  /// In de, this message translates to:
  /// **'Diese IBAN stimmt nicht. Prüfe Länge und Ziffern.'**
  String get payeeIbanInvalid;

  /// No description provided for @payeeHolder.
  ///
  /// In de, this message translates to:
  /// **'Kontoinhaber (optional)'**
  String get payeeHolder;

  /// No description provided for @payeeHolderHint.
  ///
  /// In de, this message translates to:
  /// **'Nur nötig, wenn das Konto nicht auf deinen Namen läuft.'**
  String get payeeHolderHint;

  /// No description provided for @payeeHolderInvalid.
  ///
  /// In de, this message translates to:
  /// **'Der Kontoinhaber braucht 1 bis 70 Zeichen.'**
  String get payeeHolderInvalid;

  /// No description provided for @payeeHolderWithoutIban.
  ///
  /// In de, this message translates to:
  /// **'Ein Kontoinhaber braucht eine IBAN.'**
  String get payeeHolderWithoutIban;

  /// No description provided for @payeeWero.
  ///
  /// In de, this message translates to:
  /// **'Wero'**
  String get payeeWero;

  /// No description provided for @payeeWeroHint.
  ///
  /// In de, this message translates to:
  /// **'Handynummer mit Ländervorwahl (+49 …) oder E-Mail-Adresse, mit der du Wero nutzt.'**
  String get payeeWeroHint;

  /// No description provided for @payeeWeroInvalid.
  ///
  /// In de, this message translates to:
  /// **'Gib eine Handynummer mit Ländervorwahl (+49 …) oder eine E-Mail-Adresse ein.'**
  String get payeeWeroInvalid;

  /// No description provided for @payeeSaved.
  ///
  /// In de, this message translates to:
  /// **'Zahlungsinfos gespeichert'**
  String get payeeSaved;

  /// No description provided for @payeePayPaypal.
  ///
  /// In de, this message translates to:
  /// **'Mit PayPal zahlen'**
  String get payeePayPaypal;

  /// No description provided for @payeeCopyIban.
  ///
  /// In de, this message translates to:
  /// **'IBAN kopieren'**
  String get payeeCopyIban;

  /// No description provided for @payeeCopyWero.
  ///
  /// In de, this message translates to:
  /// **'Wero-Kontakt kopieren'**
  String get payeeCopyWero;

  /// No description provided for @payeeCopyAmount.
  ///
  /// In de, this message translates to:
  /// **'Betrag kopieren'**
  String get payeeCopyAmount;

  /// No description provided for @payeeCopied.
  ///
  /// In de, this message translates to:
  /// **'Kopiert'**
  String get payeeCopied;

  /// No description provided for @payeeHolderLine.
  ///
  /// In de, this message translates to:
  /// **'Kontoinhaber: {name}'**
  String payeeHolderLine(String name);

  /// No description provided for @payeeOffline.
  ///
  /// In de, this message translates to:
  /// **'Zahlungsinfos lassen sich nur mit Verbindung laden.'**
  String get payeeOffline;

  /// No description provided for @payeeOf.
  ///
  /// In de, this message translates to:
  /// **'So möchte {name} das Geld bekommen'**
  String payeeOf(String name);

  /// No description provided for @payeeOpenFailed.
  ///
  /// In de, this message translates to:
  /// **'PayPal ließ sich nicht öffnen.'**
  String get payeeOpenFailed;

  /// No description provided for @aiAppsTitle.
  ///
  /// In de, this message translates to:
  /// **'KI-Apps'**
  String get aiAppsTitle;

  /// No description provided for @aiAppsHint.
  ///
  /// In de, this message translates to:
  /// **'Claude, Gemini, Le Chat und andere verbinden, zulassen und einschränken'**
  String get aiAppsHint;

  /// No description provided for @aiAppsCopy.
  ///
  /// In de, this message translates to:
  /// **'Adresse kopieren'**
  String get aiAppsCopy;

  /// No description provided for @settingsAiAccess.
  ///
  /// In de, this message translates to:
  /// **'Was KI-Apps in der Gruppe dürfen'**
  String get settingsAiAccess;

  /// No description provided for @settingsAiAccessHint.
  ///
  /// In de, this message translates to:
  /// **'Gilt für alle in der Gruppe, auch über Gemini und Siri; jedes Mitglied kann es für seine KI-Apps weiter einschränken. Einträge anderer ändert eine KI nur, wenn das Mitglied es selbst darf. Kopieren und Abtippen verhindert das nicht.'**
  String get settingsAiAccessHint;

  /// No description provided for @aiAccessNone.
  ///
  /// In de, this message translates to:
  /// **'Nichts'**
  String get aiAccessNone;

  /// No description provided for @aiAccessRead.
  ///
  /// In de, this message translates to:
  /// **'Nur lesen'**
  String get aiAccessRead;

  /// No description provided for @aiAccessAdd.
  ///
  /// In de, this message translates to:
  /// **'Lesen und eintragen'**
  String get aiAccessAdd;

  /// No description provided for @aiAccessEditOwn.
  ///
  /// In de, this message translates to:
  /// **'Auch eigene Einträge ändern'**
  String get aiAccessEditOwn;

  /// No description provided for @aiAccessEditAll.
  ///
  /// In de, this message translates to:
  /// **'Auch Einträge anderer ändern'**
  String get aiAccessEditAll;

  /// No description provided for @aiAppsIntro.
  ///
  /// In de, this message translates to:
  /// **'Mit Claude, ChatGPT, Gemini, Le Chat oder anderen KI-Apps nutzt du Schplitt auch per Chat, etwa „Trag 42 € Pizza ein, gezahlt von mir, für alle“ oder „Wer schuldet mir was?“. Die KI liest deine Gruppen und Salden und trägt Ausgaben und Zahlungen ein oder ändert sie, so weit du es hier erlaubst; löschen kann sie nichts.'**
  String get aiAppsIntro;

  /// No description provided for @aiAppsAddress.
  ///
  /// In de, this message translates to:
  /// **'Adresse für die KI-App'**
  String get aiAppsAddress;

  /// No description provided for @aiAppsCopiedShort.
  ///
  /// In de, this message translates to:
  /// **'Adresse kopiert'**
  String get aiAppsCopiedShort;

  /// No description provided for @aiAppsSteps.
  ///
  /// In de, this message translates to:
  /// **'Füge die Adresse in der KI-App als eigenen Connector hinzu: bei Claude unter Einstellungen → Connectors, auch hier am Handy; bei ChatGPT im Browser unter Einstellungen → Apps, sobald dort der Entwicklermodus an ist; bei Gemini unter Apps; bei Le Chat im Browser unter Connectors; bei Apps wie Conduit dort, wo sie MCP-Server verwalten. Melde dich dort mit deinem Schplitt-Konto an und stimme zu. Apps, die dein Server kennt, etwa Claude, ChatGPT und Le Chat, sind damit verbunden; andere lässt du danach hier unter „Wartet auf dich“ zu.'**
  String get aiAppsSteps;

  /// No description provided for @aiAppsPrivacy.
  ///
  /// In de, this message translates to:
  /// **'Was du der KI-App zeigst, geht an ihren Anbieter. Die Verbindung trennst du hier oder in der KI-App.'**
  String get aiAppsPrivacy;

  /// No description provided for @aiAccessTitle.
  ///
  /// In de, this message translates to:
  /// **'Was deine KI-Apps dürfen'**
  String get aiAccessTitle;

  /// No description provided for @aiAccessHint.
  ///
  /// In de, this message translates to:
  /// **'Gilt für alle deine KI-Apps und Schlüssel, auch über Gemini und Siri. Die Inhaber einer Gruppe können es dort weiter einschränken; Einträge anderer ändert eine KI nie, wenn du es selbst nicht darfst.'**
  String get aiAccessHint;

  /// No description provided for @aiAppsPending.
  ///
  /// In de, this message translates to:
  /// **'Wartet auf dich'**
  String get aiAppsPending;

  /// No description provided for @aiAppsPendingHint.
  ///
  /// In de, this message translates to:
  /// **'Diese Apps haben sich mit deinem Konto angemeldet, sehen aber noch nichts. Lass nur zu, was du selbst gerade verbunden hast, und prüfe, wohin die App gehört: den Namen kann sich jede App selbst geben.'**
  String get aiAppsPendingHint;

  /// No description provided for @aiAppOrigin.
  ///
  /// In de, this message translates to:
  /// **'Gehört zu {origin}'**
  String aiAppOrigin(String origin);

  /// No description provided for @aiAppOriginUnknown.
  ///
  /// In de, this message translates to:
  /// **'Herkunft unbekannt'**
  String get aiAppOriginUnknown;

  /// No description provided for @aiAppApprove.
  ///
  /// In de, this message translates to:
  /// **'Zulassen'**
  String get aiAppApprove;

  /// No description provided for @aiAppReject.
  ///
  /// In de, this message translates to:
  /// **'Ablehnen'**
  String get aiAppReject;

  /// No description provided for @aiAppsConnected.
  ///
  /// In de, this message translates to:
  /// **'Deine KI-Apps'**
  String get aiAppsConnected;

  /// No description provided for @aiAppApproved.
  ///
  /// In de, this message translates to:
  /// **'Zugelassen'**
  String get aiAppApproved;

  /// No description provided for @aiAppRejected.
  ///
  /// In de, this message translates to:
  /// **'Abgelehnt'**
  String get aiAppRejected;

  /// No description provided for @aiAppRemove.
  ///
  /// In de, this message translates to:
  /// **'Entfernen'**
  String get aiAppRemove;

  /// No description provided for @aiKeysTitle.
  ///
  /// In de, this message translates to:
  /// **'Schlüssel für andere KI-Apps'**
  String get aiKeysTitle;

  /// No description provided for @aiKeysHint.
  ///
  /// In de, this message translates to:
  /// **'Für Apps, die sich nicht selbst anmelden können, etwa eine lokale KI mit Ollama: Trage dort die Adresse oben und den Schlüssel als Bearer-Token ein. Ein Schlüssel öffnet nur den KI-Zugang, nicht dein Konto.'**
  String get aiKeysHint;

  /// No description provided for @aiKeyCreate.
  ///
  /// In de, this message translates to:
  /// **'Schlüssel erstellen'**
  String get aiKeyCreate;

  /// No description provided for @aiKeyName.
  ///
  /// In de, this message translates to:
  /// **'Name des Schlüssels'**
  String get aiKeyName;

  /// No description provided for @aiKeyNameInvalid.
  ///
  /// In de, this message translates to:
  /// **'Gib einen Namen mit 1 bis 100 Zeichen ein.'**
  String get aiKeyNameInvalid;

  /// No description provided for @aiKeyDays.
  ///
  /// In de, this message translates to:
  /// **'Gültig (Tage)'**
  String get aiKeyDays;

  /// No description provided for @aiKeyDaysInvalid.
  ///
  /// In de, this message translates to:
  /// **'Ein Schlüssel gilt 1 bis {max} Tage.'**
  String aiKeyDaysInvalid(int max);

  /// No description provided for @aiKeyCreated.
  ///
  /// In de, this message translates to:
  /// **'Schlüssel „{name}“'**
  String aiKeyCreated(String name);

  /// No description provided for @aiKeyOnce.
  ///
  /// In de, this message translates to:
  /// **'Kopiere ihn jetzt: Er wird nur dieses eine Mal angezeigt.'**
  String get aiKeyOnce;

  /// No description provided for @aiKeyCopy.
  ///
  /// In de, this message translates to:
  /// **'Schlüssel kopieren'**
  String get aiKeyCopy;

  /// No description provided for @aiKeyCopied.
  ///
  /// In de, this message translates to:
  /// **'Schlüssel kopiert'**
  String get aiKeyCopied;

  /// No description provided for @aiKeyExpires.
  ///
  /// In de, this message translates to:
  /// **'Gilt bis {date}'**
  String aiKeyExpires(String date);

  /// No description provided for @aiKeyRevoke.
  ///
  /// In de, this message translates to:
  /// **'Widerrufen'**
  String get aiKeyRevoke;

  /// No description provided for @aiClientsLimit.
  ///
  /// In de, this message translates to:
  /// **'Zugelassen: {used} von {max} KI-Apps und Schlüsseln. Wartende und abgelehnte Apps zählen nicht mit.'**
  String aiClientsLimit(int used, int max);

  /// No description provided for @aiAppsNotOffered.
  ///
  /// In de, this message translates to:
  /// **'Dieser Server bietet keinen Zugang für KI-Apps.'**
  String get aiAppsNotOffered;

  /// No description provided for @settingsGeneral.
  ///
  /// In de, this message translates to:
  /// **'Allgemein'**
  String get settingsGeneral;

  /// No description provided for @settingsRights.
  ///
  /// In de, this message translates to:
  /// **'Rechte'**
  String get settingsRights;

  /// No description provided for @settingsRightsSummary.
  ///
  /// In de, this message translates to:
  /// **'Was Mitglieder und KI-Apps dürfen'**
  String get settingsRightsSummary;

  /// No description provided for @settingsAtOnce.
  ///
  /// In de, this message translates to:
  /// **'Änderungen gelten sofort.'**
  String get settingsAtOnce;

  /// No description provided for @permissionAllowed.
  ///
  /// In de, this message translates to:
  /// **'Erlaubt'**
  String get permissionAllowed;

  /// No description provided for @permissionNotAllowed.
  ///
  /// In de, this message translates to:
  /// **'Nicht erlaubt'**
  String get permissionNotAllowed;

  /// No description provided for @exportSummary.
  ///
  /// In de, this message translates to:
  /// **'Tabelle (CSV) oder Bericht (PDF)'**
  String get exportSummary;

  /// No description provided for @profileTitle.
  ///
  /// In de, this message translates to:
  /// **'Profil'**
  String get profileTitle;

  /// No description provided for @themeTitle.
  ///
  /// In de, this message translates to:
  /// **'Design'**
  String get themeTitle;

  /// No description provided for @passkeysTitle.
  ///
  /// In de, this message translates to:
  /// **'Passkeys'**
  String get passkeysTitle;

  /// No description provided for @notificationsSummary.
  ///
  /// In de, this message translates to:
  /// **'Worüber dich dieses Gerät informiert'**
  String get notificationsSummary;

  /// No description provided for @notificationsSummaryOff.
  ///
  /// In de, this message translates to:
  /// **'Kommen auf diesem Gerät nicht an'**
  String get notificationsSummaryOff;

  /// No description provided for @categoriesSummary.
  ///
  /// In de, this message translates to:
  /// **'Eigene Kategorien: {count}'**
  String categoriesSummary(int count);

  /// No description provided for @aiAppsSummaryPending.
  ///
  /// In de, this message translates to:
  /// **'Wartet auf dich: {count}'**
  String aiAppsSummaryPending(int count);

  /// No description provided for @profileEmail.
  ///
  /// In de, this message translates to:
  /// **'E-Mail'**
  String get profileEmail;

  /// No description provided for @profileEmailHint.
  ///
  /// In de, this message translates to:
  /// **'Kommt von deinem Anmeldekonto.'**
  String get profileEmailHint;

  /// No description provided for @aboutTitle.
  ///
  /// In de, this message translates to:
  /// **'Über Schplitt'**
  String get aboutTitle;

  /// No description provided for @aboutAppVersion.
  ///
  /// In de, this message translates to:
  /// **'App-Version'**
  String get aboutAppVersion;

  /// No description provided for @aboutVariant.
  ///
  /// In de, this message translates to:
  /// **'Variante'**
  String get aboutVariant;

  /// No description provided for @aboutServerVersion.
  ///
  /// In de, this message translates to:
  /// **'Server-Version'**
  String get aboutServerVersion;

  /// No description provided for @aboutSystem.
  ///
  /// In de, this message translates to:
  /// **'System'**
  String get aboutSystem;

  /// No description provided for @aboutDevice.
  ///
  /// In de, this message translates to:
  /// **'Gerät'**
  String get aboutDevice;

  /// No description provided for @aboutUnknown.
  ///
  /// In de, this message translates to:
  /// **'unbekannt'**
  String get aboutUnknown;

  /// No description provided for @aboutCopy.
  ///
  /// In de, this message translates to:
  /// **'Angaben kopieren'**
  String get aboutCopy;

  /// No description provided for @aboutCopied.
  ///
  /// In de, this message translates to:
  /// **'Angaben kopiert'**
  String get aboutCopied;

  /// No description provided for @aboutCopyHint.
  ///
  /// In de, this message translates to:
  /// **'Hilft bei einer Fehlermeldung. Enthält keine persönlichen Daten.'**
  String get aboutCopyHint;

  /// No description provided for @aboutSource.
  ///
  /// In de, this message translates to:
  /// **'Quellcode'**
  String get aboutSource;

  /// No description provided for @aboutLicenseOwn.
  ///
  /// In de, this message translates to:
  /// **'Die App ist freie Software unter der MPL-2.0.'**
  String get aboutLicenseOwn;

  /// No description provided for @aboutLicenses.
  ///
  /// In de, this message translates to:
  /// **'Lizenzen'**
  String get aboutLicenses;

  /// No description provided for @aboutLicensesHint.
  ///
  /// In de, this message translates to:
  /// **'Verwendete Pakete und Schriften'**
  String get aboutLicensesHint;

  /// No description provided for @securityTitle.
  ///
  /// In de, this message translates to:
  /// **'Sicherheit'**
  String get securityTitle;

  /// No description provided for @securitySummary.
  ///
  /// In de, this message translates to:
  /// **'Passwort, Passkeys und mehr'**
  String get securitySummary;

  /// No description provided for @securityPassword.
  ///
  /// In de, this message translates to:
  /// **'Passwort'**
  String get securityPassword;

  /// No description provided for @securityPasswordHint.
  ///
  /// In de, this message translates to:
  /// **'Handy verloren? Ändere dein Passwort und wähle dabei „Von anderen Geräten abmelden“. Danach meldest du dich auch in dieser App neu an.'**
  String get securityPasswordHint;

  /// No description provided for @securityPasswordChange.
  ///
  /// In de, this message translates to:
  /// **'Passwort ändern'**
  String get securityPasswordChange;

  /// No description provided for @securityPasswordSet.
  ///
  /// In de, this message translates to:
  /// **'Passwort festlegen'**
  String get securityPasswordSet;

  /// No description provided for @securityPasswordChanged.
  ///
  /// In de, this message translates to:
  /// **'Dein neues Passwort gilt ab jetzt.'**
  String get securityPasswordChanged;

  /// No description provided for @securityTotp.
  ///
  /// In de, this message translates to:
  /// **'Zwei-Faktor-App'**
  String get securityTotp;

  /// No description provided for @securityTotpHint.
  ///
  /// In de, this message translates to:
  /// **'Fragt beim Anmelden mit Passwort zusätzlich nach einem Code aus einer App. Wer sich mit einem Passkey oder über einen Anbieter wie Google anmeldet, braucht keinen.'**
  String get securityTotpHint;

  /// No description provided for @securityTotpAdd.
  ///
  /// In de, this message translates to:
  /// **'App einrichten'**
  String get securityTotpAdd;

  /// No description provided for @securityTotpUnnamed.
  ///
  /// In de, this message translates to:
  /// **'App ohne Namen'**
  String get securityTotpUnnamed;

  /// No description provided for @securityTotpAdded.
  ///
  /// In de, this message translates to:
  /// **'App eingerichtet. Beim nächsten Anmelden mit Passwort wirst du nach einem Code gefragt.'**
  String get securityTotpAdded;

  /// No description provided for @securityTotpDeleted.
  ///
  /// In de, this message translates to:
  /// **'App entfernt.'**
  String get securityTotpDeleted;

  /// No description provided for @securityEmail.
  ///
  /// In de, this message translates to:
  /// **'E-Mail-Adresse'**
  String get securityEmail;

  /// No description provided for @securityEmailHint.
  ///
  /// In de, this message translates to:
  /// **'Die neue Adresse gilt erst, wenn du den Link in der Mail geöffnet hast. Bis dahin fragt jede neue Anmeldung nach der Adresse; gib dort die bisherige ein, um nichts zu ändern.'**
  String get securityEmailHint;

  /// No description provided for @securityEmailChange.
  ///
  /// In de, this message translates to:
  /// **'Adresse ändern'**
  String get securityEmailChange;

  /// No description provided for @securityEmailChanged.
  ///
  /// In de, this message translates to:
  /// **'Deine E-Mail-Adresse ist bestätigt.'**
  String get securityEmailChanged;

  /// No description provided for @securityCancelled.
  ///
  /// In de, this message translates to:
  /// **'Es wurde nichts geändert.'**
  String get securityCancelled;

  /// No description provided for @securityFailed.
  ///
  /// In de, this message translates to:
  /// **'Das hat nicht geklappt. Versuche es noch einmal.'**
  String get securityFailed;

  /// No description provided for @securityAccount.
  ///
  /// In de, this message translates to:
  /// **'Konto beim Anmeldedienst verwalten'**
  String get securityAccount;

  /// No description provided for @securityAccountHint.
  ///
  /// In de, this message translates to:
  /// **'Passwort, E-Mail-Adresse und alles Weitere zur Anmeldung änderst du beim Anmeldedienst dieses Servers.'**
  String get securityAccountHint;

  /// No description provided for @securityHint.
  ///
  /// In de, this message translates to:
  /// **'Zur Sicherheit musst du dich bei jeder Änderung eventuell noch einmal anmelden.'**
  String get securityHint;

  /// No description provided for @securityEmailClosed.
  ///
  /// In de, this message translates to:
  /// **'Hast du eine neue Adresse eingegeben? Dann öffne den Link in der Mail dorthin.'**
  String get securityEmailClosed;

  /// No description provided for @securityTotpUnknown.
  ///
  /// In de, this message translates to:
  /// **'Welche Apps eingerichtet sind, kann Schplitt nicht abrufen.'**
  String get securityTotpUnknown;

  /// No description provided for @securityBrowserSignOut.
  ///
  /// In de, this message translates to:
  /// **'Im Browser abmelden'**
  String get securityBrowserSignOut;

  /// No description provided for @securityBrowserSignOutHint.
  ///
  /// In de, this message translates to:
  /// **'Beendet die Anmeldung mit dem anderen Konto. Deine Daten in der App bleiben.'**
  String get securityBrowserSignOutHint;

  /// No description provided for @securityOtherAccount.
  ///
  /// In de, this message translates to:
  /// **'Die Änderung gilt für ein anderes Konto, weil dein Browser beim Anmeldedienst noch damit angemeldet ist. Tippe auf „Im Browser abmelden“ und versuche es noch einmal.'**
  String get securityOtherAccount;

  /// No description provided for @securityLinkedTitle.
  ///
  /// In de, this message translates to:
  /// **'Verknüpfte Konten'**
  String get securityLinkedTitle;

  /// No description provided for @securityLinkedHint.
  ///
  /// In de, this message translates to:
  /// **'Melde dich auch mit einem dieser Konten an. Jedes kann nur zu einem Schplitt-Konto gehören.'**
  String get securityLinkedHint;

  /// No description provided for @securityLinked.
  ///
  /// In de, this message translates to:
  /// **'Verknüpft'**
  String get securityLinked;

  /// No description provided for @securityLinkedOnly.
  ///
  /// In de, this message translates to:
  /// **'Deine einzige Anmeldemöglichkeit. Lege zuerst ein Passwort fest, wenn du sie trennen willst.'**
  String get securityLinkedOnly;

  /// No description provided for @securityLink.
  ///
  /// In de, this message translates to:
  /// **'Verknüpfen'**
  String get securityLink;

  /// No description provided for @securityLinkDone.
  ///
  /// In de, this message translates to:
  /// **'Konto verknüpft. Du kannst dich ab jetzt damit anmelden.'**
  String get securityLinkDone;

  /// No description provided for @securityLinkFailed.
  ///
  /// In de, this message translates to:
  /// **'Das Konto konnte nicht verknüpft werden. Vielleicht gehört es schon zu einem anderen Schplitt-Konto.'**
  String get securityLinkFailed;

  /// No description provided for @securityUnlink.
  ///
  /// In de, this message translates to:
  /// **'Trennen'**
  String get securityUnlink;

  /// No description provided for @securityUnlinkDone.
  ///
  /// In de, this message translates to:
  /// **'Konto getrennt.'**
  String get securityUnlinkDone;

  /// No description provided for @securityLinkNamed.
  ///
  /// In de, this message translates to:
  /// **'{name} verknüpfen'**
  String securityLinkNamed(String name);

  /// No description provided for @securityUnlinkNamed.
  ///
  /// In de, this message translates to:
  /// **'{name} trennen'**
  String securityUnlinkNamed(String name);

  /// No description provided for @securityUnlinkTitle.
  ///
  /// In de, this message translates to:
  /// **'{name} trennen?'**
  String securityUnlinkTitle(String name);

  /// No description provided for @securityUnlinkQuestion.
  ///
  /// In de, this message translates to:
  /// **'Du kannst dich dann nicht mehr mit {name} anmelden. Zur Sicherheit musst du dich eventuell noch einmal anmelden.'**
  String securityUnlinkQuestion(String name);

  /// No description provided for @securityOtherAccountNothing.
  ///
  /// In de, this message translates to:
  /// **'Es wurde nichts geändert, weil dein Browser beim Anmeldedienst mit einem anderen Konto angemeldet ist. Tippe auf „Im Browser abmelden“ und versuche es noch einmal.'**
  String get securityOtherAccountNothing;

  /// No description provided for @passkeysUnknown.
  ///
  /// In de, this message translates to:
  /// **'Welche Passkeys du hast, kann Schplitt nicht abrufen.'**
  String get passkeysUnknown;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['de', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'de':
      return AppLocalizationsDe();
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
