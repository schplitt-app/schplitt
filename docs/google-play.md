# Google Play

How the `play` build of the app is listed on Google Play, and the
answers the Play Console asks for. The store texts live in
`app/fastlane/metadata/android/` (fastlane's layout, which F-Droid reads
as well); change them there and copy them into the Play Console.

## Once: the app in the Play Console

1. **Create the app:** name as in `title.txt`, package
   `de.schepel.schplitt`, default language German, app, free. Turn
   *automatic protection* off: it adds code that sends people who
   installed the app from elsewhere to Google Play, which works against
   the APKs from GitHub releases and F-Droid.
2. **Play App Signing with the existing key,** so that the build from
   Google Play and the APK from a GitHub release carry the same
   signature and update each other. Creating the app already gives it a
   key Google generated. Before the first upload, replace it: *Test and
   release → App integrity → App signing → Change key*, which says that
   uploaded versions and installs of the test tracks are lost (there are
   none yet), then *Export and upload a key from Java keystore*:
   download `pepk.jar` and the encryption key offered there, then:

   ```sh
   java -jar pepk.jar --keystore="$HOME/.config/schplitt/schplitt-release.p12" \
     --alias=schplitt --output=schplitt-signing-key.zip --include-cert \
     --rsa-aes-encryption --encryption-key-path=encryption_public_key.pem
   ```

   PEPK asks for the passwords itself. Upload the zip and skip the new
   upload key: the release key also signs the uploads. The Digital Asset
   Links snippet on the page then names the release certificate
   (`12:79:B3:…:FC:96`); `ANDROID_APP_CERT_FINGERPRINTS` on the server
   stays that fingerprint. Never change the key after a release that
   testers or users installed: they would have to reinstall.
3. **Store listing:** title, short and full description from
   `app/fastlane/metadata/android/de-DE/` and `en-US/` (English as a
   translation of its own), and from `images/` in both: `icon.png`
   (512 × 512), `featureGraphic.png` (1024 × 500) and
   `phoneScreenshots/`. `pnpm logo:generate` (in `web/`) makes the icon
   and the feature graphic; the screenshots are taken from the emulator
   with made-up sample groups and cropped to 1080 × 2160, as Play takes
   no image longer than twice its width.
4. **Category and contact details:** app, *Finance*; e-mail
   `support@schplitt.de`, website `https://schplitt.de`, no phone
   number. All three are public.

## App content

| Question | Answer |
|---|---|
| Privacy policy | `https://schplitt.de/datenschutz` |
| Ads | No ads |
| App access | Restricted: an approved review account (`security@schplitt.de`, no admin, no second factor) that created a sample group, and the server address `https://schplitt.de`; its password is kept in the Play Console only. Google may *not* use the account for automated tests: a crawler could delete it or fill the group |
| Content rating (IARC) | *All other app types*; users communicate and share images (entries and receipts in groups), shared content is the main content, groups are invite-only and admins can remove members, nothing to report or moderate, nothing public; no violence, sexual content, purchases, location sharing or online content. Rated 12 to Teen for user-generated content |
| Target audience | 18 and over; access for users Google considers minors is not restricted, as its age estimate also hides the app from adults |
| News app, government app, health | No |
| Financial features | None (the app records expenses; it moves no money and offers no credit) |
| Account deletion | `https://schplitt.de/datenschutz#konto-loeschen`: the steps (in the app under *Account*, on the web at `https://schplitt.de/settings`), what is deleted, what stays in shared groups and how long backups keep it. Google needs a page that shows this without signing in |

## Data safety

Collected means sent to the Schplitt server the user signs in to. Data
goes to Google only for push (FCM), which processes it on the
operator's behalf; that is not sharing in Google's sense, and neither is
what members of a group see because a user added it there.

| Data type | Collected | Required | Purpose |
|---|---|---|---|
| Name | Yes | Yes | App functionality, account management |
| Email address | Yes | Yes | App functionality, account management (also, optionally, as a Wero contact in the payment details) |
| Phone number (Wero contact in the payment details) | Yes | No | App functionality |
| User IDs (account ID, the identity provider's subject) | Yes | Yes | App functionality, account management |
| Purchase history (expenses: what, when, how much) | Yes | Yes | App functionality |
| Other financial info (balances, payments; optionally a PayPal.Me name and an IBAN in the payment details, ADR 0011) | Yes | Yes | App functionality |
| Photos (receipts) | Yes | No | App functionality |
| Files and docs (receipts as PDF) | Yes | No | App functionality |
| Other user-generated content (descriptions, group names) | Yes | Yes | App functionality |
| Device or other IDs (device ID, push token) | Yes | No | App functionality (notifications) |

- Shared with third parties: no. Processed ephemerally: no.
- Encrypted in transit: yes (release builds connect over HTTPS only).
- Account creation: username and password, and OAuth (Google through
  Keycloak).
- Users can request deletion: yes (see *Account deletion*); deleting
  data without deleting the account: no, except the payment details,
  which users clear themselves under *Account*.
- Location, contacts, app interactions, crash logs, diagnostics: not
  collected. Receipt photos lose their metadata, such as the location,
  before upload.

## A release on Google Play

Every `app-v*` release attaches `schplitt-play.aab`, signed with the
release key, with the version code from `app/pubspec.yaml`. Upload it
in the Play Console to the track in question and copy the release notes
from `app/CHANGELOG.md`.

Personal developer accounts reach production only after a closed test
with at least 12 testers who stayed opted in for 14 days in a row.
