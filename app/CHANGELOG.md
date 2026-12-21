# Changelog: app

All notable changes to the Android and iOS app are documented in this file.
The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and it adheres to [Semantic Versioning](https://semver.org). Releases are
tagged `app-v` plus the version (see `docs/releasing.md`).

## [Unreleased]

### Changed

- "Passkeys" in the account settings is now "Security": next to the
  passkeys, it lets you change your password or set the first one, set up
  an authenticator app, change your e-mail address and link or unlink
  accounts such as Google, as far as the server offers it.

### Added

- Group settings → "Categories": all of a group's categories are its
  own now, the usual ones it started with included. Rename them, delete
  those you do not need and give each an icon, on servers that offer
  it. Works
  offline and in groups without an account. Works offline
  and in groups without an account.
- "About Schplitt" in the account settings, also without an account: the
  versions of the app and the server, the variant, the system and the
  device, with a button that copies them for a bug report, and the
  licences of the app's packages and fonts. The links to the privacy
  policy and the legal notice moved there; the sign-in page keeps them.

### Fixed

- With gesture navigation on Android, swiping back on a new entry, a
  dialog or another page opened from a group closes it again at once and
  keeps you in the group. Before, the first swipe closed the group
  unseen behind it, and the next one led to the list of groups.
- Changing an expense offline after deleting its category no longer ends in
  a conflict when the app syncs.
- Going back always leads up one level instead of out of the app: from the
  sign-in opened without an account to the page before it, from changing
  the server to the sign-in, from an invite to the groups. These pages
  have an arrow for it now. Only the groups, and the sign-in or server
  setup on first start, leave the app.

## [0.1.0-rc.14] - 2026-12-19

### Changed

- The account and the group settings are cards now, one per topic, each
  with what is set. A card opens a page of its own: profile, payment
  details, appearance, notifications, passkeys and AI apps, and for a
  group general, categories, permissions and export.
- What members and AI apps may do in a group applies at once, without
  "Save", like muting the group. Only names, currencies and payment
  details are still saved.
- Members without admin rights see the group's settings as plain values
  instead of greyed-out fields.
- The notifications card tells when none can arrive on this device.
- "Settings" of a group is now called "Group settings".

## [0.1.0-rc.13] - 2026-12-19

### Added

- Account → "Add passkey": sign in with fingerprint, face or device PIN
  instead of a password. Below it you see your passkeys and delete them;
  only on servers that offer it.

## [0.1.0-rc.12] - 2026-12-13

### Fixed

- "AI apps" shows an app that just signed in without leaving the page:
  pull down to reload; it also looks again every 10 seconds and when
  you come back to the app. A failed look keeps what the page shows.

### Changed

- The steps say that Claude, ChatGPT and Le Chat are connected once you
  signed in and agreed; only other apps wait under "Waiting for you".
  They also name ChatGPT and where to add the address there.

## [0.1.0-rc.11] - 2026-12-13

### Fixed

- Google Play takes the app again: the app actions' metadata now carry
  a description for people (`displayDescription`, German and English),
  without which Play refused the bundle.

## [0.1.0-rc.10] - 2026-12-13

### Added

- Account → "AI apps" (ADR 0012), on servers that offer it: the
  address to add in Claude, Gemini, Le Chat or another AI app; allowing
  or refusing AI apps that signed in, and removing them; how far your AI
  apps may go, with a slider; keys for apps that cannot sign in
  themselves, shown once when created; how many of the apps and keys the
  server allows you have (3 unless it says otherwise). Needs a
  connection.
- System assistants can use Schplitt (ADR 0012): on Android 16 and later
  Gemini through AppFunctions, on iOS Siri and Shortcuts through App
  Intents. They list the groups with your balance, tell the balance of
  one group, and record an expense you paid that everyone in the group
  shares equally, in its currency and dated today; offline too. They
  keep to how far you let AI apps go and to the group's level.
- Group settings: owners choose with a slider how far AI apps may go in
  the group, from nothing to changing others' entries; groups start at
  reading and recording. The activity log shows when it changes (server
  0.1.0-rc.11 or later).
- The activity log says when a change came through an AI app or an
  agent key, such as "von Anna über Claude (claude.ai)".

## [0.1.0-rc.9] - 2026-12-11

### Added

- Under *Account* → *Payment details* you can save a PayPal.Me name, an
  IBAN and a Wero contact. Whoever owes you money in a group sees them
  next to the suggested payment, with buttons to open PayPal and to copy
  the IBAN, the Wero contact and the amount. They are loaded when shown
  and never stored on the device (server 0.1.0-rc.10 or later)

### Changed

- The list of groups shows your own balance in each group, "You get …",
  "You owe …" or that you are settled up, instead of its currency
- A group the app loads for the first time comes in pages of 500
  entries from server 0.1.0-rc.10 on, so large groups do not need one
  huge answer
- Receipt tiles load the server's small thumbnail instead of the whole
  photo, from server 0.1.0-rc.10 on
- The app takes the receipt limits from the server (largest file,
  receipts per expense) from server 0.1.0-rc.10 on, and refuses a PDF
  that is too large before copying it
- When the server's hourly limit for receipt uploads is reached, the
  waiting receipts stay on the device and go with a later sync
- A person without an account can be removed from a group on this
  device also if expenses or payments name them; their entries and
  balance stay, and uploading the group removes them on the server too
  (server 0.1.0-rc.10 or later)
- An entry estimated offline that the server refuses because it has no
  ECB rate for its day can be sent again with a rate you type, instead
  of only being discarded
- A group's bundled notifications say how many there are and list the
  latest, also where Android shows only the summary (collapsed, on a
  watch)
- The PDF report shows Greek and Cyrillic names, which came out empty,
  and sets the group's name and the headings in bold. The app grows by
  about 1.5 MB for these fonts
- iOS asks for the camera and the photo library in German on German
  devices (not yet checked on a device)
- One "Add" button in a group records an expense, with a switch at the
  top of the form to record a payment instead
- The buttons of a group's tabs come and go with the swipe between tabs,
  instead of fading slowly once it ends
- On phones, a group uses the whole screen: the bar with *Groups* and
  *Account* shows only on the list of groups

## [0.1.0-rc.8] - 2026-12-10

### Changed

- "Change" under the `foss` app's notification settings lists the apps
  that can deliver notifications and the device's Google services, so one
  can switch between ntfy and Google. Google still takes your consent, and
  the button is gone if there is nothing else to choose

## [0.1.0-rc.7] - 2026-12-09

### Added

- The `foss` app can receive notifications through the device's Google
  services if no app such as ntfy delivers them. It asks first, and the
  account page turns it off again. Google learns when a message comes, not
  what it says. A sleeping phone gets them at once from server 0.1.0-rc.9
  on

### Changed

- The Android app compiles SQLite from its source instead of including a
  prebuilt library, and the `foss` APK can be reproduced byte for byte
  from the source (`docs/f-droid.md`). Its version no longer ends in
  `-foss`

## [0.1.0-rc.6] - 2026-12-06

### Changed

- On Android, the notifications of a group are bundled, and tapping the
  bundle opens that group. Several entries in a row, for example from
  someone who comes back online, ring once instead of once each.
  Opening a group from a notification clears that group's notifications

## [0.1.0-rc.5] - 2026-12-06

### Fixed

- Suggested transfers prefer people who were together in an expense or a
  payment, as on the server, so nobody is asked to pay someone they may
  never have met

## [0.1.0-rc.4] - 2026-12-05

### Added

- Accounts waiting for an admin's approval see that instead of their
  groups, and can check again or sign out

## [0.1.0-rc.3] - 2026-12-05

### Added

- Links to the server's privacy policy and legal notice on the sign-in
  page and in the account settings, if the server names them; they open
  in the browser

## [0.1.0-rc.2] - 2026-12-05

### Changed

- Android opens invite links of `schplitt.de` in the app
- Builds of `main` are kept for 30 days as artifacts of their workflow
  run on GitHub; releases are on
  <https://github.com/schplitt-app/schplitt/releases>

## [0.1.0-rc.1] - 2026-11-29

### Added

- Project skeleton: Flutter mobile app
- Signed Android builds: every commit on `main` publishes the foss APK,
  the play APK and the play App Bundle, signed with the project's release
  key, to the project's package registry as `schplitt-android`, version
  `sha-` plus the commit's first 12 characters. Local release builds sign
  with the keystore in `SCHPLITT_KEYSTORE` (password in
  `SCHPLITT_KEYSTORE_PASSWORD`, alias in `SCHPLITT_KEY_ALIAS`), without it
  with the debug key
- Android and iOS app, first steps: enter the server's address, sign in
  through the identity provider in the system browser (staying signed in
  with a refresh token), see your groups and create one, and sign out.
  German and English, light and dark, phone and tablet layouts. Android
  comes in two flavors: `play` and `foss` (without Google services)
- App: groups, their expenses and payments are stored on the device and
  shown without a connection. The app syncs on start, when it returns to
  the foreground, when the network comes back and on pull-to-refresh;
  changes made offline wait until they are sent. Changes the server
  refuses, for example because someone changed the same expense
  meanwhile, are shown in the group to apply again or discard. A group
  opens next to the list on tablets. Signing out removes the data from
  the device
- App: record, change and delete expenses and payments, also offline.
  Expenses split equally, by shares, by percent or by amounts, with each
  share shown as the server will compute it. Foreign currencies use the
  ECB rate; offline the app estimates with the last ECB rate it knows and
  marks the amount with ≈ until the server sets the day's rate. Entries
  others recorded open read-only unless the user may change them
- App: a group has four fixed tabs with icons: expenses, balances,
  statistics and members; the group's activity and its settings open
  from the app bar. Balances and
  the suggested transfers are computed on the device, also offline, and a
  transfer is recorded as paid with one tap. People without an account
  can be added offline; renaming them, changing roles, removing members,
  the group's settings, leaving and deleting the group need a connection
- App: invite people from the members tab, also personally for someone
  without an account, and share the link through the share sheet, by
  copying it or as a QR code; open invites are listed and can be revoked.
  The app opens invite links: from the invite page in the browser ("Open
  in the app"), pasted under "Join with a link", or directly on Android
  for the domain it is built for. An invite for another server offers to
  connect to that server while signed out
- App: attach photos and PDFs to expenses, from the camera, the photo
  library or the files, also offline: photos are made smaller and lose
  their location and other metadata, and receipts upload with the next
  sync once the expense is on the server. Receipts open in the app (PDFs
  in the system's viewer) and can be deleted offline
- App: the statistics tab shows the total, the sums by category, by month
  and by person, for the whole group or just you, for a period and a
  category; it works offline
- App: push notifications on Android (`play` flavor) about new, changed
  and deleted expenses and payments that concern you, with the group,
  the title, the amount and who recorded it. Tapping one opens the
  group. The account page sets which kinds this device receives and
  says why notifications cannot arrive; the group settings mute a group.
  Builds need a Firebase project (`schplitt.firebaseConfig`); the `foss`
  flavor contains no Firebase code and has no notifications yet
- Releases: the app has its own version and changelog. A release
  publishes the signed foss and play APKs and the play App Bundle with an
  SBOM (SPDX) of the Dart packages and a `SHA256SUMS` signed with cosign,
  and to the package registry under its version
- App: splitting by percent or by amounts shares what is left equally
  among the values that are not locked. A typed value is locked, a tap on
  its lock unlocks it or locks it as it is, and a field left empty takes
  its open part again. A stored expense opens with its values locked. The
  form says right away who is left with nothing
- App: statistics count the spending of any member, placeholders and
  members who left included, instead of only the whole group or the user
- App: the account page changes the name other members see and the
  default currency for new groups. On this device it chooses light or
  dark, a primary colour from seven (the same as the web app's) and the
  language, which follows the device unless another one is chosen.
  Notifications use the chosen language
- App: the group settings open the group's own categories. Every member
  adds new ones, also offline; admins and whoever added one rename or
  delete it, everyone while members may edit all entries. Expenses of a
  deleted category keep no category
- App: search the group's expenses and payments by title or note, and
  filter them by person, period and category, as in the web app. It works
  offline on the entries stored on the device, and the filters stay while
  another tab of the group shows
- App: several members can pay for one expense, also offline. "Several
  people paid" shows an amount per member, with the rest spread like an
  exact split; the list says who paid and what the expense means for
  you. Expenses and unsent changes stored on the device keep their payer
- App: the group settings export all expenses and payments, also
  offline, and pass the file on through the share sheet. "Table (CSV)"
  opens in Excel or LibreOffice as it is, in the format of the app's
  language, with each member's balance change per entry and their
  balance in the last row. "Report (PDF)" has the balances, how to settle
  them and every entry with its shares
- App: a group's "Activity", in the app bar next to the settings, lists who changed what and when,
  newest first by day, with the old and new value of every changed
  field. It loads from the server and says so when offline
- App: "Delete account …" on the account page deletes your account after
  you type the word "DELETE". It says beforehand which groups are deleted
  with it (those where nobody else has an account), that you stay in the
  others as a placeholder with your name, and whether your sign-in
  account goes too; if you are a group's only admin while others there
  have an account, it names the group so you can hand it over first.
  Afterwards the app forgets the account and empties its offline store.
  The activity log shows the deletion
- Notifications when someone joins a group, and payment reminders: in
  "Balances", "Remind" next to a transfer that pays you, or "Ask everyone
  to settle up", sends a notification that says what each person pays
  whom; the same person once a day, online only. Two new switches in
  the notification settings: "New members" and "Payment reminders"
- Notifications in the F-Droid version (`foss` flavor) through
  UnifiedPush: install a distributor app such as ntfy, and Schplitt uses
  it, or asks once which one if there are several. The account page shows
  which app delivers notifications and lets you change it; without one,
  it says so and links to a list of such apps
- Guest mode: use the app without a server or account. The setup and the
  sign-in page offer "Use without an account"; the app asks once for
  your name (changeable on the account page). Groups made without an
  account live only on the device, with placeholders for everyone else,
  and keep working offline with receipts, balances, statistics and
  export. After signing in, the app offers to upload them, each group's
  settings offer it later, and groups not uploaded stay on the device
  next to the account's groups, also after signing out
- Schplitt's logo, a split coin with an S: on the sign-in page in the
  primary colour, as the launcher icon (also as a themed icon from
  Android 13) and in the status bar for notifications
- Icons in the primary colour, such as the category of each expense, in
  statistics and on receipts, in lists, buttons and the title bar; on
  filled buttons they keep the button's text colour
- App: the system's back button or gesture leads from the account tab to
  the groups instead of leaving the app
- App: "All notifications" on the account page turns every kind of
  notification on this device off or on at once
- App: says so when a group is full (100 members) or has as many open
  invite links as it may (50), also for a person without an account
  added offline
- The app sends access tokens only to the server they name: if a server
  sends you to another server's sign-in, the app refuses to sign in there
  (ADR 0002)
- Back from signing up in the browser (the web app's `/signed-up` page),
  the app signs in at once

### Changed

- Shorter, clearer texts in German and English: a person without an
  account is no longer called a placeholder, and the notification
  settings explain in one sentence what reaches this device
- Tapping a currency field selects its code, so typing replaces it
  instead of giving "EURCHF"; creating a group takes a typed code like
  the profile does, or says it is unknown
- A device language the app does not speak now gets English instead of
  German, like notifications
- Explains when you are in as many groups as the server allows, and a
  full group no longer names a fixed number of members
- Signs in with more identity providers: the redirect URI is now
  `de.schepel.schplitt://oauth`, the app can name its server as a
  resource (RFC 8707), and signing out also revokes the session at
  providers whose issuer ends with a slash
