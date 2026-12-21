# Changelog: web app

All notable changes to the web app are documented in this file.
The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and it adheres to [Semantic Versioning](https://semver.org). Releases are
tagged `web-v` plus the version (see `docs/releasing.md`).

## [Unreleased]

## [0.1.0-rc.11] - 2026-12-21

### Changed

- Expenses and payments open in a dialog on every screen width, also
  next to the balances on wide screens. Its title and the buttons with
  "Save" stay in view while the form scrolls between them, so a long
  form can be saved without scrolling to its end.
- The heading of a group's entries, with "Add", stays at the top of the
  window while the list scrolls, so a new entry can always be added.

### Fixed

- In the expense and payment forms, date and category now line up with
  amount and currency above them.
- On wide screens the balances next to a group's entries scroll with
  the page instead of on their own.

## [0.1.0-rc.10] - 2026-12-21

### Changed

- "Passkeys" in the account settings is now "Security": next to the
  passkeys, it lets you change your password or set the first one, set up
  an authenticator app, change your e-mail address and link or unlink
  accounts such as Google, as far as the server offers it.

### Added

- Group settings → "Categories": all of a group's categories are its
  own now, the usual ones it started with included. Rename them, delete
  those you do not need and give each an icon, on servers that offer
  it.
- "About Schplitt" in the account settings: the versions of the web app
  and the server and the browser, with a button that copies them for a bug
  report, and the licences of Schplitt and of the packages and fonts the
  web app ships. The links to the privacy policy and the legal notice
  moved there; the sign-in page keeps them.

## [0.1.0-rc.9] - 2026-12-19

### Changed

- The account settings and the group settings are cards now, one per
  topic, each with what is set, instead of one long page. On wide
  screens the chosen topic is shown next to the cards; on narrower ones a
  card opens it in a dialog, which the browser's back button closes.
- What members and AI apps may do in a group applies at once, without
  "Save". Only names, currencies and payment details are still saved.
- Members without admin rights see the group's settings as plain values
  instead of greyed-out fields.
- "Profile and settings" is now called "Account", as in the app, and the
  settings of a group "Group settings". You can sign out there too.

## [0.1.0-rc.8] - 2026-12-19

### Added

- Settings → "Passkeys": add a passkey to sign in with fingerprint, face
  or device PIN instead of a password, see your passkeys and delete them;
  only on servers that offer it.

## [0.1.0-rc.7] - 2026-12-13

### Fixed

- Settings → "AI apps" shows an app that just signed in without
  reloading the page: it looks again every 10 seconds while visible and
  when you come back to it.

### Changed

- The steps say that Claude, ChatGPT and Le Chat are connected once you
  signed in and agreed; only other apps wait under "Waiting for you".
  They also name ChatGPT and where to add the address there.

## [0.1.0-rc.6] - 2026-12-13

### Added

- Settings → "AI apps" shows the address to add in Claude, Gemini, Le
  Chat or another AI app, with a copy button and the steps; only on
  servers that offer it (ADR 0012). There you allow or refuse AI apps
  that signed in, remove them, choose how far your AI apps may go, and
  create keys for apps that cannot sign in themselves. It tells how many
  of the apps and keys the server allows you have (3 unless it says
  otherwise).
- Group settings: owners choose how far AI apps may go in the group; the
  activity log shows when it changes. Both levels are sliders from
  nothing to changing others' entries and start at reading and
  recording.
- The activity log says when a change came through an AI app or an
  agent key, such as "von Anna über Claude (claude.ai)".

## [0.1.0-rc.5] - 2026-12-11

### Added

- Under _Settings_ → _Payment details_ you can save a PayPal.Me name,
  an IBAN and a Wero contact. Whoever owes you money in a group sees them
  next to the suggested payment, with buttons to open PayPal and to copy
  the IBAN, the Wero contact and the amount
- PDF receipts open in the page instead of being downloaded
- The list of expenses and payments shows how many receipts an expense
  has
- The list of groups shows what you get or owe in each group, or that you
  are settled up, instead of its currency
- Photo receipts show the server's small thumbnails, so opening an
  expense no longer loads whole photos

### Changed

- One "Add" button opens the form for an expense, with a switch at the
  top to record a payment instead, which says what a payment is. The
  separate payment button, which testers did not understand, is gone
- The CSV export and the report check their sums against the balances
  and load again if another member moved an entry meanwhile
- The largest receipt and the receipts per expense come from the server
  instead of being fixed at 10 MiB and 10

## [0.1.0-rc.4] - 2026-12-05

### Added

- Accounts waiting for approval see that instead of the app, and can check
  again or sign out. Admins approve or decline them under "Approve
  accounts" in the account menu (`/admin/accounts`)

## [0.1.0-rc.3] - 2026-12-05

### Added

- Links to the server's privacy policy and legal notice on the sign-in
  page and in the settings, if the server names them

## [0.1.0-rc.2] - 2026-12-05

### Changed

- Releases are published on
  <https://github.com/schplitt-app/schplitt/releases>; their
  `SHA256SUMS` is signed with the new key in `deploy/cosign.pub`

## [0.1.0-rc.1] - 2026-11-29

### Added

- Project skeleton: SvelteKit web app
- Web app: lists the user's groups, creates groups with a base currency,
  and shows a group with its members. The account menu switches between
  light and dark appearance and between German and English, and signs
  out. Sessions that ended and an unreachable server are explained
- Web app: a group shows its expenses and payments in one timeline, newest
  first, with what each expense means for the user, and finds entries by
  text, category, person and period. Members add, change and delete
  expenses, split equally, by shares, by percent or by amounts with a
  preview of every share, and record payments. Shares, percent and amounts
  start as equal parts, the first people in the list getting what does not
  divide evenly, and follow the amount until a value is typed. Entries in
  other currencies show the ECB rate of their day and the converted amount
  before saving, or take a rate typed in by hand
- Web app: a group has the same tabs as in the app, expenses, balances,
  statistics and members, each with an icon; buttons next to the
  group's name open its activity and settings. On wide screens columns
  replace the members and balances tabs.
  Balances show what everyone gets or owes, members who left included,
  and the payments that settle the group; each one is recorded as a
  payment in two clicks. Members add, rename and remove people without an
  account, owners make others admins, and invite links come with a QR
  code, as general links or as personal ones that hand a placeholder
  over; open links are listed and can be revoked. The invite page
  `/invite` shows where a link leads before signing in and keeps the
  link through the sign-in. Owners rename the group, change its currency
  and what members may do, or delete it; everyone may leave
- Web app: expenses keep photos and PDFs of their receipts. Files picked
  for a new expense are uploaded once it is saved, those of a saved one at
  once, with a retry when an upload fails. Photos are made smaller (at most
  2560 pixels on the longest edge) and stored as JPEG without their
  location and other metadata; PDFs and HEIC photos the browser cannot
  read are stored as they are. Photos show as thumbnails and open in a new
  tab, PDFs are downloaded. Whoever may change an expense adds and deletes
  its receipts; everyone in the group sees them
- Web app: the statistics tab shows where a group's money went, side by
  side on wide screens: the total, ranked bars per category, a column
  chart per month (LayerChart) with a table beside it, and what every
  member paid and their share. Filters narrow it to the user's own share,
  a period (presets or own dates) and a category; they stay in the URL
- Web app: the invite page offers to open the invite in the app
- Releases: the web app has its own version and changelog. A release
  publishes the built web app as an archive for other web servers, with
  an SBOM (SPDX) and a `SHA256SUMS` signed with cosign; the server's
  images keep containing the web app
- Web app: splitting by percent or by amounts shares what is left equally
  among the values that are not locked. A typed value is locked, a tap on
  its lock unlocks it or locks it as it is, and a field left empty takes
  its open part again. A stored expense opens with its values locked. The
  form says right away who is left with nothing
- Web app: statistics count the spending of any member, placeholders and
  members who left included, instead of only the whole group or the user
- Web app: a page "Profile and settings", opened from the account menu,
  changes the name other members see and the default currency for new
  groups. Appearance (light or dark), a primary colour from seven and the
  language moved there from the account menu; they apply in this browser
  only. The language can follow the browser again ("Automatic")
- Web app: the group settings list the group's own categories. Every
  member adds new ones; admins and whoever added one rename or delete it,
  everyone while members may edit all entries. Expenses of a deleted
  category keep no category
- Web app: several members can pay for one expense. "Several people
  paid" shows an amount per member, with the rest spread like an exact
  split; the list says who paid ("You and Bruno paid", "3 people paid")
  and what the expense means for the user
- Web app: the group settings export all expenses and payments. "Table
  (CSV)" downloads a file that opens in Excel or LibreOffice as it is, in
  the format of the chosen language, with each member's balance change
  per entry and their balance in the last row. "Report (PDF)" shows the
  balances, how to settle them and every entry with its shares, laid out
  for printing or saving as PDF from the browser's print dialog
- Web app: a group's "Activity", next to its name, lists who changed what and when,
  newest first by day: expenses and payments added, changed or deleted,
  members added, joining, leaving or removed, categories and settings.
  Changes show their old and new values, such as "Amount: €80.00 →
  €90.00"
- Web app: delete your account in "Profile and settings". The dialog says
  beforehand which groups are deleted with it (those where nobody else
  has an account) and that you stay in the others as a placeholder with
  your name; if you are a group's only admin while others there have an
  account, it names the group so you can hand it over first. Deleting
  needs the word "DELETE" typed, and the activity log shows it
- Web app: remind people to pay from the balances. "Remind" next to each
  transfer that pays you sends that person a notification in the app;
  "Ask everyone to settle up" reminds everyone who pays. You can remind
  the same person once a day, and the balances show when you last did
- Web app: Schplitt's logo, a split coin with an S, in the primary
  colour next to the name in the top bar, on the sign-in page and on
  invitations, and as the browser tab's and home screen's icon
- Web app: icons in the primary colour, such as the category of each
  expense, the search field, and the icons on buttons; on filled and
  destructive buttons they keep the button's text colour
- Web app: a layout for wide screens. From 1024 pixels your groups stay
  in a column on the left of every page, with "New group" below them
  and the open group's members below that, to invite and manage them;
  the start page opens the group you used last. From 1280 pixels the
  expenses get a third column on the right with your balance, how the
  group settles up and everyone's balance; an expense or payment you
  open, add or record as paid is edited there, next to the list,
  instead of in a dialog
- Web app: says so when a group is full (100 members) or has as many open
  invite links as it may (50)
- `/signed-up`: after signing up at the identity provider from the app,
  this page leads back into the app

### Changed

- Shorter, clearer texts in German and English, worded like the app's:
  a person without an account is no longer called a placeholder, and
  errors say in a few words what happened and what to do
- From 1024 px the groups and members sit in a column of their own, set
  off from the page from the top bar down; from 1280 px the balances
  next to the entries form a card, with the transfers as rows
- A group's activity and settings have their own heading with the way
  back to the group instead of the group's tabs; pressing their button
  again closes them and returns to the tab they were opened from
- A browser language the app does not speak now gets English instead of
  German, like the app and notifications
- The form for an expense fits the side panel on wide screens again; with
  long names or a split by percent it stuck out and scrolled sideways
- Explains when you are in as many groups as the server allows, and a
  full group no longer names a fixed number of members
