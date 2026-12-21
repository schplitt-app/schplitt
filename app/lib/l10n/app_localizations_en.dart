// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appName => 'Schplitt';

  @override
  String get loading => 'Loading …';

  @override
  String get tryAgain => 'Try again';

  @override
  String get cancel => 'Cancel';

  @override
  String get navGroups => 'Groups';

  @override
  String get navAccount => 'Account';

  @override
  String get serverSetupTitle => 'Which server should Schplitt use?';

  @override
  String get serverSetupIntro =>
      'Enter the address of the Schplitt server that you or someone in your group runs.';

  @override
  String get serverAddress => 'Server address';

  @override
  String get serverAddressHint => 'e.g. schplitt.example.org';

  @override
  String get serverAddressInvalid => 'That is not a valid address.';

  @override
  String get serverAddressInsecure => 'The address must start with https://.';

  @override
  String get serverNotSchplitt =>
      'There is no Schplitt server at this address.';

  @override
  String get serverContinue => 'Continue';

  @override
  String get serverChange => 'Change server';

  @override
  String get signIn => 'Sign in';

  @override
  String get signOut => 'Sign out';

  @override
  String get signInIntro =>
      'Share expenses with your group and always see who owes whom.';

  @override
  String get signInSignedUp => 'Your account is ready. Sign in to get started.';

  @override
  String signInServer(String host) {
    return 'Server: $host';
  }

  @override
  String get signInFailed => 'Sign-in failed. Please try again.';

  @override
  String get signInUnavailable =>
      'The sign-in service is unreachable. Please try again later.';

  @override
  String get signInForeign =>
      'This server sends you to another server\'s sign-in. To protect your account there, the app does not sign in.';

  @override
  String get errorOffline => 'Server unreachable. Check your connection.';

  @override
  String get errorSignedOut =>
      'Your session has expired. Please sign in again.';

  @override
  String get errorForbidden => 'Your role in this group does not allow this.';

  @override
  String get errorNotFound =>
      'Not found, or you are not a member of this group.';

  @override
  String get errorConflict =>
      'Someone has just changed this. Reload and try again.';

  @override
  String get errorInvalid => 'Please check your input.';

  @override
  String get errorRateLimited => 'Too many requests. Please wait a moment.';

  @override
  String get errorServer => 'Server error. Please try again later.';

  @override
  String get groupsTitle => 'Your groups';

  @override
  String get groupsEmpty => 'No groups yet. Create one or get invited.';

  @override
  String groupSettlesIn(String currency) {
    return 'Settles in $currency';
  }

  @override
  String get groupSettled => 'You are settled up';

  @override
  String get roleOwner => 'Admin';

  @override
  String get groupCreate => 'New group';

  @override
  String get groupCreateTitle => 'Create group';

  @override
  String get groupCreateDescription =>
      'You are the group\'s admin and can invite people.';

  @override
  String get groupName => 'Name';

  @override
  String get groupNameHint => 'e.g. Rome 2027 or Flat share';

  @override
  String get groupNameInvalid => 'The name needs 1 to 100 characters.';

  @override
  String get groupBaseCurrency => 'Group currency';

  @override
  String get groupBaseCurrencyHint =>
      'Balances are settled in this currency. Expenses may use others.';

  @override
  String get groupCreateSubmit => 'Create group';

  @override
  String get accountTitle => 'Account';

  @override
  String get accountEmailNone => 'No verified email address';

  @override
  String get passkeysHint =>
      'Sign in with your fingerprint, face or device PIN instead of a password.';

  @override
  String get passkeyAdd => 'Add passkey';

  @override
  String get passkeyUnnamed => 'Passkey without a name';

  @override
  String passkeySince(String date) {
    return 'Added on $date';
  }

  @override
  String passkeyDelete(String name) {
    return 'Delete $name';
  }

  @override
  String get passkeyDeleted =>
      'Passkey deleted. Remove it from your device’s passwords too, or it keeps suggesting it.';

  @override
  String get passkeyKept => 'No passkey was deleted.';

  @override
  String get passkeyDeleteFailed =>
      'The passkey could not be deleted. Your browser may be signed in to the sign-in service with another account. Tap “Sign out in the browser” and try again.';

  @override
  String get passkeyAdded =>
      'Passkey added. You can sign in with it from now on.';

  @override
  String get passkeyCancelled => 'No passkey was added.';

  @override
  String get passkeyOtherAccount =>
      'The passkey now belongs to another account, because your browser is still signed in to the sign-in service with it. Tap “Sign out in the browser” and add it once more. To delete the other one, sign in to Schplitt with that account.';

  @override
  String get passkeyFailed =>
      'The passkey could not be added. Please try again.';

  @override
  String get accountServer => 'Server';

  @override
  String get profileName => 'Name';

  @override
  String get profileNameHint => 'How others see you.';

  @override
  String get profileCurrency => 'Default currency';

  @override
  String get profileCurrencyHint => 'Suggested for new groups.';

  @override
  String get profileCurrencyInvalid => 'Choose a currency from the list.';

  @override
  String get profileSaved => 'Profile saved';

  @override
  String get deviceHint => 'Applies to this device only.';

  @override
  String get appearance => 'Appearance';

  @override
  String get themeSystem => 'System';

  @override
  String get themeLight => 'Light';

  @override
  String get themeDark => 'Dark';

  @override
  String get accentTitle => 'Colour';

  @override
  String get accentJade => 'Jade';

  @override
  String get accentOcean => 'Ocean';

  @override
  String get accentIndigo => 'Indigo';

  @override
  String get accentPlum => 'Plum';

  @override
  String get accentRust => 'Rust';

  @override
  String get accentOchre => 'Ochre';

  @override
  String get accentSlate => 'Slate';

  @override
  String get language => 'Language';

  @override
  String get languageAuto => 'Automatic (as the device)';

  @override
  String get languageGerman => 'Deutsch';

  @override
  String get languageEnglish => 'English';

  @override
  String get signOutFailed =>
      'You are signed out of the app, but still signed in to the sign-in service until that session ends.';

  @override
  String get syncNow => 'Sync now';

  @override
  String get syncRunning => 'Syncing …';

  @override
  String get syncOffline =>
      'Offline. Changes are sent once the server is reachable.';

  @override
  String get syncFailed => 'Sync failed. Tap to try again.';

  @override
  String syncPending(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count changes not sent yet',
      one: '1 change not sent yet',
    );
    return '$_temp0';
  }

  @override
  String get syncIssuesTitle => 'Not sent';

  @override
  String get syncIssueConflict =>
      'Someone changed this meanwhile. Your change was not applied.';

  @override
  String get syncIssueReapply => 'Apply again';

  @override
  String get syncIssueDismiss => 'Discard';

  @override
  String get syncIssueEnterRate => 'Enter rate';

  @override
  String get syncIssueRateTitle => 'Enter rate';

  @override
  String get syncIssueRateHint =>
      'The server has no ECB rate for this day. With your rate the entry is sent again.';

  @override
  String get errorExchangeRateRequired =>
      'The server has no ECB rate for this day.';

  @override
  String get syncIssueGone => 'Not possible: it no longer exists.';

  @override
  String syncIssueExpense(String title) {
    return 'Expense “$title”';
  }

  @override
  String get syncIssuePayment => 'Payment';

  @override
  String syncIssueCategory(String name) {
    return 'Category “$name”';
  }

  @override
  String syncIssuePlaceholder(String name) {
    return 'Person “$name”';
  }

  @override
  String get syncIssueReceipt => 'Receipt';

  @override
  String get syncIssueMemberRemoval => 'Removing a person';

  @override
  String get groupSelect => 'Choose a group on the left.';

  @override
  String get entriesEmpty => 'No expenses or payments yet.';

  @override
  String get entriesNoneMatch => 'Nothing found. Adjust the filters.';

  @override
  String get entriesSearch => 'Search';

  @override
  String get entriesSearchHint => 'Title or note';

  @override
  String get entriesSearchClear => 'Clear search';

  @override
  String get entriesFilters => 'Filters';

  @override
  String entriesFiltersActive(int count) {
    return '$count active';
  }

  @override
  String get filterMember => 'Person';

  @override
  String get filterMemberAny => 'Everyone';

  @override
  String get filterReset => 'Reset filters';

  @override
  String get entryPending => 'Not sent yet';

  @override
  String get memberYou => 'You';

  @override
  String memberRemoved(String name) {
    return '$name (left)';
  }

  @override
  String entryPaidBy(String name) {
    return '$name paid';
  }

  @override
  String get entryPaidByYou => 'You paid';

  @override
  String entryPaidByYouAnd(String name) {
    return 'You and $name paid';
  }

  @override
  String entryPaidByTwo(String first, String second) {
    return '$first and $second paid';
  }

  @override
  String entryPaidByCount(int count) {
    return '$count people paid';
  }

  @override
  String entryYouGet(String amount) {
    return 'you get $amount';
  }

  @override
  String entryYourShare(String amount) {
    return 'your share $amount';
  }

  @override
  String entryYouOwe(String amount) {
    return 'you owe $amount';
  }

  @override
  String get entryNotInvolved => 'not involved';

  @override
  String get entryPayment => 'Payment';

  @override
  String entryOriginalAmount(String amount) {
    return 'paid as $amount';
  }

  @override
  String entryPaymentFromTo(String from, String to) {
    return '$from to $to';
  }

  @override
  String entryPaymentYouTo(String to) {
    return 'You to $to';
  }

  @override
  String entryPaymentToYou(String from) {
    return '$from to you';
  }

  @override
  String get categoryNone => 'No category';

  @override
  String get categoryGroceries => 'Groceries';

  @override
  String get categoryRestaurants => 'Restaurants & cafés';

  @override
  String get categoryTransport => 'Transport';

  @override
  String get categoryAccommodation => 'Accommodation';

  @override
  String get categoryActivities => 'Activities';

  @override
  String get categoryShopping => 'Shopping';

  @override
  String get categoryHousehold => 'Household';

  @override
  String get categoryRent => 'Rent';

  @override
  String get categoryUtilities => 'Utilities';

  @override
  String get categoryHealth => 'Health';

  @override
  String get categoryGifts => 'Gifts';

  @override
  String get categoryOther => 'Other';

  @override
  String get signOutPendingTitle => 'Changes not sent';

  @override
  String signOutPendingBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count changes have not reached the server and are lost if you sign out.',
      one: '1 change has not reached the server and is lost if you sign out.',
    );
    return '$_temp0';
  }

  @override
  String get signOutAnyway => 'Sign out anyway';

  @override
  String get accountDeleteTitle => 'Delete account';

  @override
  String get accountDeleteBlocked =>
      'You are the only admin of these groups. Make someone else an admin there first:';

  @override
  String get accountDeletePlaceholders =>
      'In your groups you stay as a person without an account, with your name. Expenses, payments and balances stay.';

  @override
  String accountDeleteGroups(String groups) {
    return 'Groups where nobody else has an account are deleted: $groups.';
  }

  @override
  String get accountDeleteProviderToo =>
      'Your sign-in account is deleted as well.';

  @override
  String get accountDeleteProviderStays =>
      'Your account at the sign-in service stays. Delete it there if you like.';

  @override
  String accountDeletePending(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count changes have not reached the server yet and are lost.',
      one: '1 change has not reached the server yet and is lost.',
    );
    return '$_temp0';
  }

  @override
  String accountDeleteConfirm(String word) {
    return 'Type “$word” to confirm';
  }

  @override
  String get accountDeleteWord => 'DELETE';

  @override
  String get accountDeleteFinal => 'Delete account for good';

  @override
  String get accountDeleted => 'Your account is deleted.';

  @override
  String get syncIssueExpenseUnnamed => 'Expense';

  @override
  String get syncIssueCategoryUnnamed => 'Category';

  @override
  String get syncIssueChange => 'Change';

  @override
  String get entryAdd => 'Add';

  @override
  String get entryAddLabel => 'Add an expense or payment';

  @override
  String get entryKind => 'Expense or payment';

  @override
  String get entryKindExpense => 'Expense';

  @override
  String get entryKindPayment => 'Payment';

  @override
  String get expenseCreateTitle => 'Add expense';

  @override
  String get expenseEditTitle => 'Edit expense';

  @override
  String get expenseViewTitle => 'Expense';

  @override
  String get expenseTitle => 'What for?';

  @override
  String get expenseTitleHint => 'e.g. Dinner';

  @override
  String get expenseTitleInvalid => 'The title needs 1 to 200 characters.';

  @override
  String get amount => 'Amount';

  @override
  String get amountInvalid =>
      'Enter an amount above zero, with no more decimals than the currency has.';

  @override
  String get currency => 'Currency';

  @override
  String get date => 'Date';

  @override
  String get category => 'Category';

  @override
  String get payer => 'Paid by';

  @override
  String get payersSeveral => 'Several people paid';

  @override
  String get payersHint =>
      'Together the amounts make up the total. Open values share the rest; what you type is locked.';

  @override
  String get payersNone => 'At least one person has to have paid.';

  @override
  String get split => 'Split';

  @override
  String get splitEqual => 'Equally';

  @override
  String get splitShares => 'Shares';

  @override
  String get splitPercent => 'Percent';

  @override
  String get splitExact => 'Amounts';

  @override
  String get splitEqualHint => 'Everyone selected pays the same.';

  @override
  String get splitSharesHint => 'For example 2 for a couple, 1 for one person.';

  @override
  String get splitPercentHint =>
      'Together 100%. Open values share the rest; what you type is locked.';

  @override
  String get splitExactHint =>
      'Together the whole amount. Open values share the rest; what you type is locked.';

  @override
  String splitValueShares(String name) {
    return 'Shares of $name';
  }

  @override
  String splitValuePercent(String name) {
    return 'Percent of $name';
  }

  @override
  String splitValueExact(String name) {
    return 'Amount of $name';
  }

  @override
  String splitPercentOpen(String percent) {
    return '$percent % still open.';
  }

  @override
  String splitPercentOver(String percent) {
    return '$percent % too much.';
  }

  @override
  String splitExactOpen(String amount) {
    return '$amount still open.';
  }

  @override
  String splitExactOver(String amount) {
    return '$amount too much.';
  }

  @override
  String get splitNoParticipants => 'At least one person must take part.';

  @override
  String splitInvalidValue(String names) {
    return 'Check the values of: $names.';
  }

  @override
  String splitLock(String name) {
    return 'Lock the value of $name';
  }

  @override
  String splitUnlock(String name) {
    return 'Unlock the value of $name';
  }

  @override
  String splitZeroValue(String names) {
    return 'Nothing is left for $names. Unlock a value or untick them.';
  }

  @override
  String get note => 'Note (optional)';

  @override
  String get noteTooLong => 'The note may have at most 2000 characters.';

  @override
  String get rateLoading => 'Loading the rate …';

  @override
  String rateEcb(String date, String from, String rate, String to) {
    return 'ECB rate of $date: 1 $from = $rate $to';
  }

  @override
  String rateStored(String from, String rate, String to) {
    return 'Stored ECB rate: 1 $from = $rate $to';
  }

  @override
  String rateEstimate(String date, String from, String rate, String to) {
    return 'Estimated offline with the ECB rate of $date: 1 $from = $rate $to. The server sets the day\'s rate when the change arrives.';
  }

  @override
  String rateConverted(String amount) {
    return 'That is $amount.';
  }

  @override
  String rateConvertedEstimate(String amount) {
    return 'That is about $amount.';
  }

  @override
  String get rateUnavailable =>
      'The server has no ECB rate for this day. Enter it yourself.';

  @override
  String get rateFailed =>
      'The ECB rate cannot load offline. Enter it yourself.';

  @override
  String get rateManual => 'Use my own rate';

  @override
  String rateLabel(String from, String to) {
    return 'Rate: 1 $from in $to';
  }

  @override
  String get rateInvalid =>
      'Enter a number above zero with at most 10 decimals.';

  @override
  String get save => 'Save';

  @override
  String get delete => 'Delete';

  @override
  String get deleteConfirmTitle => 'Delete for real?';

  @override
  String expenseDeleteConfirm(String title) {
    return '“$title” is deleted for everyone in the group.';
  }

  @override
  String get paymentDeleteConfirm =>
      'The payment is deleted for everyone in the group.';

  @override
  String entryCreatedBy(String name) {
    return 'Recorded by $name';
  }

  @override
  String get paymentCreateTitle => 'Record payment';

  @override
  String get paymentEditTitle => 'Edit payment';

  @override
  String get paymentViewTitle => 'Payment';

  @override
  String get paymentDescription =>
      'Money one person gave another, for example to settle up.';

  @override
  String get paymentFrom => 'Who paid?';

  @override
  String get paymentTo => 'To whom?';

  @override
  String get paymentSameMember => 'Choose two different people.';

  @override
  String get expenseReadOnly =>
      'Only admins and whoever recorded or paid this expense may change it.';

  @override
  String get paymentReadOnly =>
      'Only admins and whoever recorded, made or received this payment may change it.';

  @override
  String entryEstimated(String amount) {
    return '≈ $amount';
  }

  @override
  String get entryEstimatedHint =>
      'Estimated. The server sets the rate when the change arrives.';

  @override
  String get entryGone => 'This entry no longer exists.';

  @override
  String get entrySaveFailed => 'Saving failed. Please try again.';

  @override
  String get rateMissing =>
      'The rate is missing. Wait a moment or enter it yourself.';

  @override
  String get tabEntries => 'Expenses';

  @override
  String get tabBalances => 'Balances';

  @override
  String get tabMembers => 'Members';

  @override
  String get groupSettings => 'Group settings';

  @override
  String myBalanceGets(String amount) {
    return 'You get $amount';
  }

  @override
  String myBalanceOwes(String amount) {
    return 'You owe $amount';
  }

  @override
  String get myBalanceSettled => 'You are settled up.';

  @override
  String get balancesShow => 'Settle up';

  @override
  String get balancesTitle => 'Balances';

  @override
  String get balanceGets => 'gets';

  @override
  String get balanceOwes => 'owes';

  @override
  String get balanceSettled => 'settled up';

  @override
  String get balancesEstimated =>
      'Includes amounts estimated offline. They become exact once everything is sent.';

  @override
  String get transfersTitle => 'How to settle up';

  @override
  String get transfersHint =>
      'These payments settle everyone up. Record each payment once it is made.';

  @override
  String get transfersNone => 'Everyone is settled up.';

  @override
  String get transferRecord => 'Record as paid';

  @override
  String transferRecordLabel(String from, String to, String amount) {
    return 'Record a payment of $amount from $from to $to';
  }

  @override
  String get transferRecordDescription =>
      'Amount and people are filled in. Adjust them if the payment differed.';

  @override
  String get memberOwner => 'Admin';

  @override
  String get memberPlaceholder => 'no account';

  @override
  String get membersPlaceholderHint =>
      'People without an account are just a name. Invite them personally later and they take over their expenses and balance.';

  @override
  String memberActions(String name) {
    return 'Actions for $name';
  }

  @override
  String get memberRename => 'Rename';

  @override
  String get memberMakeOwner => 'Make admin';

  @override
  String get memberMakeMember => 'Remove admin rights';

  @override
  String get memberStepDown => 'Give up admin rights';

  @override
  String get memberRemove => 'Remove';

  @override
  String memberRemoveTitle(String name) {
    return 'Remove $name?';
  }

  @override
  String memberRemoveQuestion(String name) {
    return '$name will no longer see the group. Expenses, payments and balance stay.';
  }

  @override
  String get placeholderAdd => 'Person without account';

  @override
  String get placeholderAddTitle => 'Add a person without an account';

  @override
  String get placeholderAddDescription => 'For anyone without an account.';

  @override
  String get placeholderAddSubmit => 'Add';

  @override
  String get placeholderRenameTitle => 'Rename';

  @override
  String get memberNameInvalid => 'The name needs 1 to 100 characters.';

  @override
  String get settingsReadOnly => 'Only admins change these settings.';

  @override
  String get settingsCurrencyHint =>
      'Can only change while there are no expenses or payments.';

  @override
  String get settingsPermissions => 'What members may do';

  @override
  String get settingsPermissionsHint => 'Admins may always do everything.';

  @override
  String get permissionInvite => 'Invite people';

  @override
  String get permissionInviteHint =>
      'Create invite links. Turned off, members\' links stop working.';

  @override
  String get permissionManageMembers => 'Manage members';

  @override
  String get permissionManageMembersHint =>
      'Add, rename and remove people without an account; remove members who are not admins.';

  @override
  String get permissionEditAll => 'Edit all entries';

  @override
  String get permissionEditAllHint =>
      'Otherwise only what they recorded or paid themselves.';

  @override
  String get settingsSaved => 'Saved';

  @override
  String get settingsOnline =>
      'Changes to the group and its members need a connection to the server.';

  @override
  String get leaveHint =>
      'Your expenses, payments and balance stay. A new invite brings you back.';

  @override
  String get leaveSubmit => 'Leave group';

  @override
  String leaveConfirmTitle(String group) {
    return 'Leave “$group”?';
  }

  @override
  String get leaveConfirmQuestion =>
      'You will no longer see the group. An open balance stays.';

  @override
  String get groupDeleteHint =>
      'Deletes the group with all expenses, payments and receipts, for every member.';

  @override
  String get groupDeleteSubmit => 'Delete group';

  @override
  String groupDeleteConfirmTitle(String group) {
    return 'Delete “$group”?';
  }

  @override
  String get groupDeleteConfirmQuestion =>
      'Every member loses the group with all entries. This cannot be undone.';

  @override
  String get errorLastOwner =>
      'The group needs an admin. Make someone else an admin first, or delete the group.';

  @override
  String get errorBaseCurrencyLocked =>
      'The currency is fixed because the group already has expenses or payments.';

  @override
  String get errorGroupFull =>
      'The group is full. This server allows no more members.';

  @override
  String get errorTooManyGroups =>
      'You are already in as many groups as this server allows. Leave a group before you create or join another.';

  @override
  String get errorTooManyInvites =>
      'The group already has 50 open invite links. Revoke one first.';

  @override
  String get errorTooManyAiClients =>
      'You already have as many AI apps and keys as this server allows. Remove an app or revoke a key first.';

  @override
  String get errorUnsentChanges =>
      'Your changes in this group have not been sent yet. Wait for them or discard them.';

  @override
  String get inviteCreate => 'Invite';

  @override
  String get inviteTitle => 'Invite people';

  @override
  String get inviteDescription =>
      'Anyone with the link can join the group while it is valid.';

  @override
  String invitePersonalTitle(String name) {
    return 'Invite $name';
  }

  @override
  String invitePersonalDescription(String name) {
    return 'Whoever opens the link becomes $name and takes over their expenses and balance. It works once.';
  }

  @override
  String get inviteLifetime => 'Valid for';

  @override
  String inviteHours(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count hours',
      one: '1 hour',
    );
    return '$_temp0';
  }

  @override
  String inviteDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days',
      one: '1 day',
    );
    return '$_temp0';
  }

  @override
  String get inviteMaxUses => 'How often it can be used';

  @override
  String get inviteUsesAny => 'Any number of times';

  @override
  String inviteUsesLimit(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Up to $count times',
      one: 'Once',
    );
    return '$_temp0';
  }

  @override
  String get inviteCreateSubmit => 'Create link';

  @override
  String get inviteLink => 'Invite link';

  @override
  String inviteLinkHint(String date) {
    return 'Valid until $date. The link shows only now: copy or share it right away.';
  }

  @override
  String get inviteCopy => 'Copy link';

  @override
  String get inviteCopied => 'Link copied';

  @override
  String get inviteShare => 'Share';

  @override
  String inviteShareText(String group, String link) {
    return 'Join the group “$group” on Schplitt: $link';
  }

  @override
  String get inviteQrLabel => 'QR code with the invite link';

  @override
  String get inviteQrHint => 'Or scan it with a camera.';

  @override
  String get invitesTitle => 'Open invites';

  @override
  String get invitesNone => 'No open invites.';

  @override
  String get inviteGeneral => 'Invite link';

  @override
  String invitePersonalFor(String name) {
    return 'Personal, for $name';
  }

  @override
  String inviteCreatedBy(String name) {
    return 'By $name';
  }

  @override
  String inviteUntil(String date) {
    return 'until $date';
  }

  @override
  String inviteUses(int uses) {
    return 'Used: $uses';
  }

  @override
  String inviteUsesOf(int uses, int max) {
    return 'Used: $uses of $max';
  }

  @override
  String get inviteRevoke => 'Revoke';

  @override
  String get inviteRevoked => 'Invite revoked';

  @override
  String get memberInvitePersonal => 'Invite personally';

  @override
  String get invitePageTitle => 'Invite';

  @override
  String inviteFrom(String name) {
    return '$name invites you to';
  }

  @override
  String inviteMemberCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count members',
      one: '1 member',
    );
    return '$_temp0';
  }

  @override
  String inviteValidUntil(String date) {
    return 'valid until $date';
  }

  @override
  String inviteAsPlaceholder(String name) {
    return 'You join as $name and take over the expenses and balance under that name.';
  }

  @override
  String get inviteJoin => 'Join';

  @override
  String get inviteSignIn => 'Sign in and join';

  @override
  String get inviteSignInHint =>
      'Sign in to join. Without an account, create one while signing in.';

  @override
  String inviteServer(String host) {
    return 'This invite belongs to the server $host.';
  }

  @override
  String inviteConnectedTo(String host) {
    return 'The app is connected to $host at the moment.';
  }

  @override
  String inviteConnect(String host) {
    return 'Connect to $host and sign in';
  }

  @override
  String inviteSignOutFirst(String host) {
    return 'To join, sign out under \"Account\" and connect the app to $host.';
  }

  @override
  String get inviteInvalidTitle => 'This link does not work';

  @override
  String get inviteInvalid =>
      'The invite has expired, been used up or revoked. Ask for a new link.';

  @override
  String get inviteMissing => 'Open the complete invite link again.';

  @override
  String get inviteRefusedTitle => 'You cannot accept this invite';

  @override
  String get inviteAlreadyMember =>
      'You are or were a member of this group already, so a personal invite does not work.';

  @override
  String get inviteJoinedLater =>
      'Joined. The group appears after the next sync.';

  @override
  String get inviteToGroups => 'To your groups';

  @override
  String get inviteJoinWithLink => 'Join with a link';

  @override
  String get invitePasteHint => 'Paste the invite link.';

  @override
  String get invitePasteInvalid => 'This is not a complete invite link.';

  @override
  String get inviteOpen => 'Open';

  @override
  String get inviteOtherServerTitle => 'Invite for another server';

  @override
  String get receiptsTitle => 'Receipts';

  @override
  String receiptsHint(String size) {
    return 'Photos or PDFs up to $size. Photos are scaled down; location and other metadata are removed.';
  }

  @override
  String receiptsLimit(int count) {
    return 'An expense has at most $count receipts.';
  }

  @override
  String get receiptAdd => 'Attach receipt';

  @override
  String get receiptCamera => 'Take a photo';

  @override
  String get receiptGallery => 'From the gallery';

  @override
  String get receiptFile => 'PDF or other file';

  @override
  String get receiptPhoto => 'Photo';

  @override
  String get receiptPdf => 'PDF';

  @override
  String get receiptPreparing => 'preparing …';

  @override
  String get receiptWithExpense => 'saved with the expense';

  @override
  String get receiptWaiting => 'waiting to upload';

  @override
  String receiptRemove(String name) {
    return 'Remove $name';
  }

  @override
  String receiptDelete(String name) {
    return 'Delete $name';
  }

  @override
  String get receiptDeleteTitle => 'Delete the receipt?';

  @override
  String get receiptDeleteConfirm =>
      'Nobody in the group will see the receipt any more.';

  @override
  String receiptTooLarge(String size) {
    return 'The file is larger than $size.';
  }

  @override
  String get receiptNotAReceipt => 'This is neither a photo nor a PDF.';

  @override
  String get receiptRefusedTooLarge => 'The file is too large for the server.';

  @override
  String get receiptRefusedTooMany => 'This expense cannot take more receipts.';

  @override
  String get receiptRefused => 'The server did not accept the receipt.';

  @override
  String get receiptFileMissing => 'The file is no longer on the device.';

  @override
  String get receiptOpenFailed => 'The receipt cannot be opened.';

  @override
  String get receiptNoViewer => 'No app found to show PDFs.';

  @override
  String get receiptViewTitle => 'Receipt';

  @override
  String receiptOpen(String name) {
    return 'Open $name';
  }

  @override
  String get tabStatistics => 'Statistics';

  @override
  String get statsScope => 'Whose spending';

  @override
  String get statsScopeGroup => 'Whole group';

  @override
  String get filterPeriod => 'Period';

  @override
  String get periodAll => 'All time';

  @override
  String get periodThisMonth => 'This month';

  @override
  String get periodLastMonth => 'Last month';

  @override
  String get periodThisYear => 'This year';

  @override
  String get periodLastYear => 'Last year';

  @override
  String get periodLast12Months => 'Last 12 months';

  @override
  String get periodCustom => 'Custom period …';

  @override
  String periodRange(String from, String to) {
    return '$from – $to';
  }

  @override
  String get filterCategory => 'Category';

  @override
  String get filterCategoryAny => 'All categories';

  @override
  String get statsTotalGroup => 'Total spending';

  @override
  String get statsTotalMe => 'Your share';

  @override
  String statsTotalMember(String name) {
    return 'Share of $name';
  }

  @override
  String statsPaidMe(String amount) {
    return 'You paid $amount.';
  }

  @override
  String statsPaidMember(String name, String amount) {
    return '$name paid $amount.';
  }

  @override
  String get statsEmpty =>
      'No expenses yet. Once there are some, you see here where the money goes.';

  @override
  String get statsNoneMatch =>
      'No expenses for this. Choose another period or category.';

  @override
  String get statsCategoriesTitle => 'By category';

  @override
  String get statsMonthsTitle => 'By month';

  @override
  String get statsMembersTitle => 'By person';

  @override
  String get statsMembersHint =>
      'What each person paid and how large their share is.';

  @override
  String get statsPaid => 'paid';

  @override
  String get statsShare => 'share';

  @override
  String statsMonthAmount(String month, String amount) {
    return '$month: $amount';
  }

  @override
  String get receiptUnreadable => 'The file cannot be read.';

  @override
  String get pushChannelName => 'Group activity';

  @override
  String get pushSummaryOne => '1 update';

  @override
  String pushSummaryOther(String count) {
    return '$count updates';
  }

  @override
  String get pushSomeone => 'Someone';

  @override
  String pushExpenseCreatedBy(String name, String title, String amount) {
    return '$name added “$title”: $amount';
  }

  @override
  String pushExpenseCreated(String title, String amount) {
    return 'New expense “$title”: $amount';
  }

  @override
  String pushExpenseChanged(String title, String amount) {
    return 'Expense “$title” changed: $amount';
  }

  @override
  String pushExpenseDeleted(String title, String amount) {
    return 'Expense “$title” deleted: $amount';
  }

  @override
  String pushPaymentCreated(String from, String to, String amount) {
    return 'New payment from $from to $to: $amount';
  }

  @override
  String pushPaymentChanged(String from, String to, String amount) {
    return 'Payment from $from to $to changed: $amount';
  }

  @override
  String pushPaymentDeleted(String from, String to, String amount) {
    return 'Payment from $from to $to deleted: $amount';
  }

  @override
  String pushPaymentCreatedToYou(String from, String amount) {
    return 'New payment from $from to you: $amount';
  }

  @override
  String pushPaymentChangedToYou(String from, String amount) {
    return 'Payment from $from to you changed: $amount';
  }

  @override
  String pushPaymentDeletedToYou(String from, String amount) {
    return 'Payment from $from to you deleted: $amount';
  }

  @override
  String pushPaymentCreatedFromYou(String to, String amount) {
    return 'New payment from you to $to: $amount';
  }

  @override
  String pushPaymentChangedFromYou(String to, String amount) {
    return 'Payment from you to $to changed: $amount';
  }

  @override
  String pushPaymentDeletedFromYou(String to, String amount) {
    return 'Payment from you to $to deleted: $amount';
  }

  @override
  String get pushExpenseCreatedUnknown => 'New expense';

  @override
  String get pushExpenseChangedUnknown => 'An expense was changed';

  @override
  String get pushExpenseDeletedUnknown => 'An expense was deleted';

  @override
  String get pushPaymentCreatedUnknown => 'New payment';

  @override
  String get pushPaymentChangedUnknown => 'A payment was changed';

  @override
  String get pushPaymentDeletedUnknown => 'A payment was deleted';

  @override
  String pushMemberJoined(String name) {
    return '$name joined the group';
  }

  @override
  String pushReminder(String name) {
    return '$name asks you to settle up';
  }

  @override
  String pushReminderOwes(String name, String payments) {
    return '$name asks you to settle up: $payments';
  }

  @override
  String pushReminderPayment(String amount, String to) {
    return '$amount to $to';
  }

  @override
  String get notificationsTitle => 'Notifications';

  @override
  String get notificationsHint =>
      'For this device. You only hear about what concerns you, never about your own changes.';

  @override
  String get notifyAll => 'All notifications';

  @override
  String get notifyNewExpenses => 'New expenses';

  @override
  String get notifyChangedExpenses => 'Changed or deleted expenses';

  @override
  String get notifyPayments => 'Payments';

  @override
  String get notifyNewMembers => 'New members';

  @override
  String get notifyPaymentReminders => 'Payment reminders';

  @override
  String get notificationsUnavailableBuild =>
      'This version of the app receives no notifications.';

  @override
  String get notificationsUnavailableServices =>
      'Notifications need Google Play services, which this device lacks.';

  @override
  String get notificationsUnavailableDistributor =>
      'Notifications need a delivery app such as ntfy. Install one and come back.';

  @override
  String get notificationsFindService => 'Find an app';

  @override
  String get googlePushTitle => 'Notifications through Google?';

  @override
  String get googlePushBody =>
      'No app that delivers notifications, such as ntfy, is installed on this device. Schplitt can receive them through the device\'s Google services instead.\n\nGoogle then learns that and when a message arrives, but not what it says. You can change this at any time under “Account”.';

  @override
  String get googlePushBodyInstead =>
      'Schplitt then receives notifications through the device\'s Google services instead of an app such as ntfy.\n\nGoogle then learns that and when a message arrives, but not what it says. You can change this at any time under “Account”.';

  @override
  String get googlePushDecline => 'Not now';

  @override
  String get googlePushUse => 'Use Google services';

  @override
  String get notificationsGoogleOffer =>
      'Or receive them through this device\'s Google services.';

  @override
  String get notificationsGoogleUse => 'Use';

  @override
  String get notificationsGoogleName => 'Google services';

  @override
  String get notificationsGoogleStop => 'Stop using';

  @override
  String get notificationsService => 'Delivered by';

  @override
  String get notificationsServiceNone => 'No delivery app chosen';

  @override
  String get notificationsServiceTitle => 'Deliver notifications through';

  @override
  String get notificationsServiceChoose => 'Choose';

  @override
  String get notificationsServiceChange => 'Change';

  @override
  String get notificationsServerOff =>
      'This server sends no notifications to this app.';

  @override
  String get notificationsAsk => 'Schplitt may not show notifications yet.';

  @override
  String get notificationsBlocked =>
      'Notifications for Schplitt are off in the device settings.';

  @override
  String get notificationsAllow => 'Allow';

  @override
  String get notificationsOpenSettings => 'Open settings';

  @override
  String get notificationsNotRegistered =>
      'This device is not registered with the server yet. That happens with the next sync.';

  @override
  String get groupMuteTitle => 'Mute';

  @override
  String get groupMuteHint =>
      'No notifications from this group on any of your devices. Only for you.';

  @override
  String get categoriesTitle => 'Categories';

  @override
  String get categoriesHint =>
      'Every group has the usual categories. Add your own, such as \"Ski pass\", and delete those you do not need.';

  @override
  String get categoriesNone => 'The group has no categories.';

  @override
  String get categoriesRightsHint =>
      'Admins and whoever created a category may rename or delete it; only admins may delete and restore the usual ones. Everyone may, if members may edit all entries.';

  @override
  String get categoryAdd => 'New category';

  @override
  String get categoryAddTitle => 'Add a category';

  @override
  String get categoryAddSubmit => 'Add';

  @override
  String get categoryRenameTitle => 'Edit the category';

  @override
  String get categoryNameInvalid => 'The name needs 1 to 50 characters.';

  @override
  String get categoryNameTaken =>
      'The group already has a category with this name.';

  @override
  String categoryActions(String name) {
    return 'Actions for $name';
  }

  @override
  String get categoryRename => 'Edit';

  @override
  String categoryDeleteTitle(String name) {
    return 'Delete “$name”?';
  }

  @override
  String get categoryDeleteQuestion =>
      'Its expenses lose the category. This cannot be undone.';

  @override
  String get categoryDeleteBuiltInQuestion =>
      'Its expenses lose the category. You can restore it, but those expenses stay without one.';

  @override
  String get categoriesDeletedTitle => 'Deleted categories';

  @override
  String get categoryRestore => 'Restore';

  @override
  String get categoryIcon => 'Icon';

  @override
  String categoryIconName(String icon) {
    String _temp0 = intl.Intl.selectLogic(icon, {
      'basket': 'Basket',
      'restaurant': 'Cutlery',
      'bus': 'Bus',
      'bed': 'Bed',
      'ticket': 'Ticket',
      'bag': 'Shopping bag',
      'home': 'House',
      'key': 'Key',
      'bolt': 'Lightning',
      'health': 'Health',
      'gift': 'Gift',
      'fuel': 'Fuel',
      'car': 'Car',
      'parking': 'Parking',
      'plane': 'Plane',
      'train': 'Train',
      'bike': 'Bike',
      'coffee': 'Coffee',
      'drinks': 'Drinks',
      'ski': 'Skiing',
      'beach': 'Beach',
      'sport': 'Sport',
      'music': 'Music',
      'culture': 'Culture',
      'pet': 'Pet',
      'child': 'Child',
      'education': 'Education',
      'phone': 'Phone',
      'wifi': 'Internet',
      'tools': 'Tools',
      'cleaning': 'Cleaning',
      'clothes': 'Clothes',
      'haircut': 'Haircut',
      'pharmacy': 'Pharmacy',
      'donation': 'Donation',
      'insurance': 'Insurance',
      'camera': 'Camera',
      'game': 'Games',
      'film': 'Film',
      'other': 'Tag',
    });
    return '$_temp0';
  }

  @override
  String categoryRestoreName(String name) {
    return 'Restore $name';
  }

  @override
  String get exportTitle => 'Export';

  @override
  String get exportHint =>
      'All expenses and payments as a table for Excel or LibreOffice, or as a PDF report with balances. Works offline too.';

  @override
  String get exportCsv => 'Table (CSV)';

  @override
  String get exportReport => 'Report (PDF)';

  @override
  String get exportFailed => 'The export did not work.';

  @override
  String get exportTypeExpense => 'Expense';

  @override
  String get exportRowBalance => 'Balance';

  @override
  String get exportColumnDate => 'Date';

  @override
  String get exportColumnType => 'Type';

  @override
  String get exportColumnDescription => 'Description';

  @override
  String get exportColumnCategory => 'Category';

  @override
  String get exportColumnPaidBy => 'Paid by';

  @override
  String get exportColumnAmount => 'Amount';

  @override
  String get exportColumnCurrency => 'Currency';

  @override
  String get exportColumnRate => 'Rate';

  @override
  String exportColumnBaseAmount(String currency) {
    return 'Amount in $currency';
  }

  @override
  String get exportColumnNote => 'Note';

  @override
  String get reportTitle => 'Report';

  @override
  String reportCreated(String date) {
    return 'Created on $date';
  }

  @override
  String reportPeriod(String from, String to) {
    return '$from to $to';
  }

  @override
  String get reportEntries => 'Expenses and payments';

  @override
  String get reportNoEntries => 'The group has no entries yet.';

  @override
  String reportPage(int page, int pages) {
    return 'Page $page of $pages';
  }

  @override
  String get tabActivity => 'Activity';

  @override
  String get activityEmpty =>
      'No changes yet. From now on, this shows who changed what.';

  @override
  String get activityLoadMore => 'Load older';

  @override
  String activityBy(String name) {
    return 'by $name';
  }

  @override
  String get activityByYou => 'by you';

  @override
  String activityVia(String by, String agent) {
    return '$by via $agent';
  }

  @override
  String get activityViaKey => 'an AI key';

  @override
  String activityQuoted(String text) {
    return '“$text”';
  }

  @override
  String get activityYes => 'yes';

  @override
  String get activityNo => 'no';

  @override
  String get activityValueNone => 'none';

  @override
  String get activityRoleMember => 'Member';

  @override
  String activityAmountConverted(String amount, String base) {
    return '$amount ($base)';
  }

  @override
  String activityExpenseSummary(String amount, String payers) {
    return '$amount, paid by $payers';
  }

  @override
  String get activityGroupCreated => 'Group created';

  @override
  String get activityGroupChanged => 'Settings changed';

  @override
  String activityMemberAdded(String name) {
    return 'Person without an account added: $name';
  }

  @override
  String activityMemberJoined(String name) {
    return 'Joined: $name';
  }

  @override
  String activityMemberClaimed(String placeholder, String name) {
    return '$placeholder taken over by $name';
  }

  @override
  String activityMemberLeft(String name) {
    return 'Left: $name';
  }

  @override
  String activityMemberRemoved(String name) {
    return 'Removed: $name';
  }

  @override
  String activityMemberAccountDeleted(String name) {
    return 'Account deleted: $name stays as a person without an account';
  }

  @override
  String activityMemberChanged(String name) {
    return 'Member changed: $name';
  }

  @override
  String activityCategoryCreated(String name) {
    return 'Category added: $name';
  }

  @override
  String activityCategoryChanged(String name) {
    return 'Category renamed: $name';
  }

  @override
  String activityCategoryRestored(String name) {
    return 'Category restored: $name';
  }

  @override
  String activityCategoryDeleted(String name) {
    return 'Category deleted: $name';
  }

  @override
  String activityExpenseCreated(String title) {
    return 'Expense added: $title';
  }

  @override
  String activityExpenseChanged(String title) {
    return 'Expense changed: $title';
  }

  @override
  String activityExpenseDeleted(String title) {
    return 'Expense deleted: $title';
  }

  @override
  String activityPaymentCreated(String from, String to) {
    return 'Payment added: $from to $to';
  }

  @override
  String activityPaymentChanged(String from, String to) {
    return 'Payment changed: $from to $to';
  }

  @override
  String activityPaymentDeleted(String from, String to) {
    return 'Payment deleted: $from to $to';
  }

  @override
  String get activityFieldName => 'Name';

  @override
  String get activityFieldBaseCurrency => 'Base currency';

  @override
  String get activityFieldRole => 'Role';

  @override
  String get activityFieldTitle => 'Title';

  @override
  String get activityFieldCategory => 'Category';

  @override
  String get activityFieldDate => 'Date';

  @override
  String get activityFieldAmount => 'Amount';

  @override
  String get activityFieldPayers => 'Paid by';

  @override
  String get activityFieldShares => 'Split between';

  @override
  String get activityFieldNote => 'Note';

  @override
  String get activityFieldFrom => 'From';

  @override
  String get activityFieldTo => 'To';

  @override
  String get reminderSend => 'Remind';

  @override
  String reminderSendLabel(String name, String amount) {
    return 'Remind $name of $amount';
  }

  @override
  String reminderSentMinutesAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Reminded $count minutes ago',
      one: 'Reminded 1 minute ago',
    );
    return '$_temp0';
  }

  @override
  String reminderSentHoursAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Reminded $count hours ago',
      one: 'Reminded 1 hour ago',
    );
    return '$_temp0';
  }

  @override
  String get reminderAskAll => 'Ask everyone to settle up';

  @override
  String get reminderAskAllHint =>
      'Everyone with an account who pays in the settlement gets a notification, at most once a day.';

  @override
  String get reminderAllReminded =>
      'You reminded everyone in the last 24 hours.';

  @override
  String reminderSent(String names) {
    return 'Reminder sent to $names.';
  }

  @override
  String get reminderOffline => 'Reminders need a connection.';

  @override
  String get errorRemindedRecently =>
      'You already reminded them in the last 24 hours.';

  @override
  String get errorNothingOwed => 'Nobody owes anything in the settlement.';

  @override
  String get errorNotRemindable => 'This person cannot be reminded.';

  @override
  String get guestNameTitle => 'Your name on this device';

  @override
  String get guestNameDescription =>
      'Your name in groups on this device. Once you upload one, your account\'s name applies there.';

  @override
  String get guestNameDefault => 'Me';

  @override
  String get guestModeHint =>
      'No server? Create groups on this device only and upload them later.';

  @override
  String get guestModeStart => 'Use without an account';

  @override
  String get groupCreateLocalDescription =>
      'The group stays on this device. Add everyone else as people without an account.';

  @override
  String get groupsEmptyGuest => 'No groups on this device yet. Create one.';

  @override
  String get guestBannerTitle => 'Not signed in';

  @override
  String get guestBannerHint => 'You only see groups on this device.';

  @override
  String get localGroupTitle => 'Only on this device';

  @override
  String get localGroupUploadHint =>
      'Upload the group to invite others and use several devices.';

  @override
  String get localGroupSignInHint =>
      'Sign in to upload the group and invite others.';

  @override
  String get activityLocal =>
      'The server keeps the activity. It starts once the group is uploaded.';

  @override
  String get uploadTitle => 'Upload groups?';

  @override
  String get uploadDescription =>
      'These groups are on this device only. Uploaded ones then belong to your account; the others stay here.';

  @override
  String get uploadLater => 'Later';

  @override
  String get uploadSubmit => 'Upload';

  @override
  String uploadDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count groups uploaded.',
      one: 'Group uploaded.',
    );
    return '$_temp0';
  }

  @override
  String uploadFailed(String names, String reason) {
    return 'Not uploaded: $names. $reason';
  }

  @override
  String get uploadIdTaken =>
      'The server already knows this group from another account.';

  @override
  String get guestAccountHint =>
      'With an account on a Schplitt server you share groups and use several devices. Groups on this device stay.';

  @override
  String get guestConnect => 'Connect to a server';

  @override
  String get guestModeContinue => 'Continue without signing in';

  @override
  String get groupSignedOut => 'Sign in to see this group.';

  @override
  String get legalLinks => 'Legal';

  @override
  String get privacyPolicy => 'Privacy policy';

  @override
  String get legalNotice => 'Legal notice';

  @override
  String get linkOpenFailed => 'The page can\'t be opened.';

  @override
  String get accountPendingTitle => 'Your account is waiting for approval';

  @override
  String get accountPendingText =>
      'Whoever runs this server has been told and will look at your account soon. You\'ll get an e-mail as soon as you can get started.';

  @override
  String get accountPendingCheck => 'Check again';

  @override
  String get errorAccountPending =>
      'Your account is still waiting for approval.';

  @override
  String get payeeTitle => 'Payment details';

  @override
  String get payeeHint =>
      'Whoever owes you money in a group sees these next to the suggested payment. All of it is optional; Schplitt does not move money itself.';

  @override
  String get payeeNone => 'Nothing saved yet';

  @override
  String get payeePaypal => 'PayPal.Me name';

  @override
  String get payeePaypalHint => 'Your name or your own paypal.me link.';

  @override
  String get payeePaypalInvalid =>
      'Enter your PayPal.Me name of letters and digits, or your paypal.me link.';

  @override
  String get payeePaypalCheck => 'Check the link once';

  @override
  String get payeeIban => 'IBAN';

  @override
  String get payeeIbanInvalid =>
      'This IBAN is not right. Check its length and digits.';

  @override
  String get payeeHolder => 'Account holder (optional)';

  @override
  String get payeeHolderHint =>
      'Only needed if the account is not in your name.';

  @override
  String get payeeHolderInvalid =>
      'The account holder needs 1 to 70 characters.';

  @override
  String get payeeHolderWithoutIban => 'An account holder needs an IBAN.';

  @override
  String get payeeWero => 'Wero';

  @override
  String get payeeWeroHint =>
      'Mobile number with country code (+44 …) or the e-mail address you use Wero with.';

  @override
  String get payeeWeroInvalid =>
      'Enter a mobile number with country code (+44 …) or an e-mail address.';

  @override
  String get payeeSaved => 'Payment details saved';

  @override
  String get payeePayPaypal => 'Pay with PayPal';

  @override
  String get payeeCopyIban => 'Copy IBAN';

  @override
  String get payeeCopyWero => 'Copy Wero contact';

  @override
  String get payeeCopyAmount => 'Copy amount';

  @override
  String get payeeCopied => 'Copied';

  @override
  String payeeHolderLine(String name) {
    return 'Account holder: $name';
  }

  @override
  String get payeeOffline => 'Payment details need a connection.';

  @override
  String payeeOf(String name) {
    return 'How $name wants to get the money';
  }

  @override
  String get payeeOpenFailed => 'PayPal could not be opened.';

  @override
  String get aiAppsTitle => 'AI apps';

  @override
  String get aiAppsHint =>
      'Connect, allow and limit Claude, Gemini, Le Chat and others';

  @override
  String get aiAppsCopy => 'Copy address';

  @override
  String get settingsAiAccess => 'What AI apps may do in the group';

  @override
  String get settingsAiAccessHint =>
      'For everyone in the group, through Gemini and Siri too; each member can limit it further for their AI apps. An AI changes others\' entries only if the member may themselves. It doesn\'t stop anyone from copying or typing things out.';

  @override
  String get aiAccessNone => 'Nothing';

  @override
  String get aiAccessRead => 'Read only';

  @override
  String get aiAccessAdd => 'Read and record';

  @override
  String get aiAccessEditOwn => 'Also change own entries';

  @override
  String get aiAccessEditAll => 'Also change others\' entries';

  @override
  String get aiAppsIntro =>
      'With Claude, ChatGPT, Gemini, Le Chat or other AI apps you use Schplitt by chat too, such as “Add 42 € pizza, paid by me, for everyone” or “Who owes me what?”. The AI reads your groups and balances and records or changes expenses and payments, as far as you allow here; it cannot delete anything.';

  @override
  String get aiAppsAddress => 'Address for the AI app';

  @override
  String get aiAppsCopiedShort => 'Address copied';

  @override
  String get aiAppsSteps =>
      'Add the address as a custom connector in the AI app: in Claude under Settings → Connectors, on this phone too; in ChatGPT in the browser under Settings → Apps, once developer mode is on there; in Gemini under Apps; in Le Chat in the browser under Connectors; in apps such as Conduit where they manage MCP servers. Sign in there with your Schplitt account and agree. Apps your server knows, such as Claude, ChatGPT and Le Chat, are then connected; allow others here under “Waiting for you”.';

  @override
  String get aiAppsPrivacy =>
      'What you show the AI app goes to its vendor. You disconnect it here or in the AI app.';

  @override
  String get aiAccessTitle => 'What your AI apps may do';

  @override
  String get aiAccessHint =>
      'For all your AI apps and keys, through Gemini and Siri too. A group\'s owners can limit it further there; an AI never changes others\' entries if you may not yourself.';

  @override
  String get aiAppsPending => 'Waiting for you';

  @override
  String get aiAppsPendingHint =>
      'These apps signed in with your account but see nothing yet. Only allow what you just connected yourself, and check where the app belongs: any app can pick its own name.';

  @override
  String aiAppOrigin(String origin) {
    return 'Belongs to $origin';
  }

  @override
  String get aiAppOriginUnknown => 'Origin unknown';

  @override
  String get aiAppApprove => 'Allow';

  @override
  String get aiAppReject => 'Refuse';

  @override
  String get aiAppsConnected => 'Your AI apps';

  @override
  String get aiAppApproved => 'Allowed';

  @override
  String get aiAppRejected => 'Refused';

  @override
  String get aiAppRemove => 'Remove';

  @override
  String get aiKeysTitle => 'Keys for other AI apps';

  @override
  String get aiKeysHint =>
      'For apps that cannot sign in themselves, such as a local AI with Ollama: enter the address above there and the key as bearer token. A key only opens the AI access, not your account.';

  @override
  String get aiKeyCreate => 'Create key';

  @override
  String get aiKeyName => 'Key name';

  @override
  String get aiKeyNameInvalid => 'Enter a name of 1 to 100 characters.';

  @override
  String get aiKeyDays => 'Valid (days)';

  @override
  String aiKeyDaysInvalid(int max) {
    return 'A key is valid for 1 to $max days.';
  }

  @override
  String aiKeyCreated(String name) {
    return 'Key “$name”';
  }

  @override
  String get aiKeyOnce => 'Copy it now: it is shown only this once.';

  @override
  String get aiKeyCopy => 'Copy key';

  @override
  String get aiKeyCopied => 'Key copied';

  @override
  String aiKeyExpires(String date) {
    return 'Valid until $date';
  }

  @override
  String get aiKeyRevoke => 'Revoke';

  @override
  String aiClientsLimit(int used, int max) {
    return 'Allowed: $used of $max AI apps and keys. Waiting and refused apps do not count.';
  }

  @override
  String get aiAppsNotOffered => 'This server offers no access for AI apps.';

  @override
  String get settingsGeneral => 'General';

  @override
  String get settingsRights => 'Permissions';

  @override
  String get settingsRightsSummary => 'What members and AI apps may do';

  @override
  String get settingsAtOnce => 'Changes apply at once.';

  @override
  String get permissionAllowed => 'Allowed';

  @override
  String get permissionNotAllowed => 'Not allowed';

  @override
  String get exportSummary => 'Table (CSV) or report (PDF)';

  @override
  String get profileTitle => 'Profile';

  @override
  String get themeTitle => 'Theme';

  @override
  String get passkeysTitle => 'Passkeys';

  @override
  String get notificationsSummary => 'What this device tells you about';

  @override
  String get notificationsSummaryOff => 'Do not arrive on this device';

  @override
  String categoriesSummary(int count) {
    return 'Own categories: $count';
  }

  @override
  String aiAppsSummaryPending(int count) {
    return 'Waiting for you: $count';
  }

  @override
  String get profileEmail => 'Email';

  @override
  String get profileEmailHint => 'Comes from your sign-in account.';

  @override
  String get aboutTitle => 'About Schplitt';

  @override
  String get aboutAppVersion => 'App version';

  @override
  String get aboutVariant => 'Variant';

  @override
  String get aboutServerVersion => 'Server version';

  @override
  String get aboutSystem => 'System';

  @override
  String get aboutDevice => 'Device';

  @override
  String get aboutUnknown => 'unknown';

  @override
  String get aboutCopy => 'Copy details';

  @override
  String get aboutCopied => 'Details copied';

  @override
  String get aboutCopyHint =>
      'Helps with a bug report. Contains no personal data.';

  @override
  String get aboutSource => 'Source code';

  @override
  String get aboutLicenseOwn => 'The app is free software under the MPL-2.0.';

  @override
  String get aboutLicenses => 'Licences';

  @override
  String get aboutLicensesHint => 'Packages and fonts used';

  @override
  String get securityTitle => 'Security';

  @override
  String get securitySummary => 'Password, passkeys and more';

  @override
  String get securityPassword => 'Password';

  @override
  String get securityPasswordHint =>
      'Lost a phone? Change your password and choose “Sign out from other devices” there. Afterwards you sign in to this app again too.';

  @override
  String get securityPasswordChange => 'Change password';

  @override
  String get securityPasswordSet => 'Set a password';

  @override
  String get securityPasswordChanged =>
      'Your new password applies from now on.';

  @override
  String get securityTotp => 'Authenticator app';

  @override
  String get securityTotpHint =>
      'Asks for a code from an app when you sign in with your password. Signing in with a passkey or through a provider such as Google needs none.';

  @override
  String get securityTotpAdd => 'Set up an app';

  @override
  String get securityTotpUnnamed => 'App without a name';

  @override
  String get securityTotpAdded =>
      'App set up. The next time you sign in with your password, you are asked for a code.';

  @override
  String get securityTotpDeleted => 'App removed.';

  @override
  String get securityEmail => 'Email address';

  @override
  String get securityEmailHint =>
      'The new address only applies once you opened the link in the mail. Until then, every new sign-in asks for the address; enter the current one there to change nothing.';

  @override
  String get securityEmailChange => 'Change address';

  @override
  String get securityEmailChanged => 'Your email address is confirmed.';

  @override
  String get securityCancelled => 'Nothing was changed.';

  @override
  String get securityFailed => 'That didn\'t work. Please try again.';

  @override
  String get securityAccount => 'Manage your account at the sign-in service';

  @override
  String get securityAccountHint =>
      'Change your password, email address and everything else about signing in at this server\'s sign-in service.';

  @override
  String get securityHint =>
      'To be safe, you may have to sign in again for each change.';

  @override
  String get securityEmailClosed =>
      'Did you enter a new address? Then open the link in the mail sent to it.';

  @override
  String get securityTotpUnknown =>
      'Schplitt cannot read which apps are set up.';

  @override
  String get securityBrowserSignOut => 'Sign out in the browser';

  @override
  String get securityBrowserSignOutHint =>
      'Ends the sign-in with the other account. Your data in the app stays.';

  @override
  String get securityOtherAccount =>
      'The change applies to another account, because your browser is still signed in to the sign-in service with it. Tap “Sign out in the browser” and try again.';

  @override
  String get securityLinkedTitle => 'Linked accounts';

  @override
  String get securityLinkedHint =>
      'Sign in with one of these accounts too. Each can belong to one Schplitt account only.';

  @override
  String get securityLinked => 'Linked';

  @override
  String get securityLinkedOnly =>
      'Your only way to sign in. Set a password first if you want to unlink it.';

  @override
  String get securityLink => 'Link';

  @override
  String get securityLinkDone =>
      'Account linked. You can sign in with it from now on.';

  @override
  String get securityLinkFailed =>
      'The account could not be linked. It may already belong to another Schplitt account.';

  @override
  String get securityUnlink => 'Unlink';

  @override
  String get securityUnlinkDone => 'Account unlinked.';

  @override
  String securityLinkNamed(String name) {
    return 'Link $name';
  }

  @override
  String securityUnlinkNamed(String name) {
    return 'Unlink $name';
  }

  @override
  String securityUnlinkTitle(String name) {
    return 'Unlink $name?';
  }

  @override
  String securityUnlinkQuestion(String name) {
    return 'You can no longer sign in with $name then. To be safe, you may have to sign in again first.';
  }

  @override
  String get securityOtherAccountNothing =>
      'Nothing was changed, because your browser is signed in to the sign-in service with another account. Tap “Sign out in the browser” and try again.';

  @override
  String get passkeysUnknown => 'Schplitt cannot read which passkeys you have.';
}
