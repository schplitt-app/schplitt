# Google Play

How the `play` build of the app is listed on Google Play, and the
answers the Play Console asks for. The store texts live in
`app/fastlane/metadata/android/` (fastlane's layout, which F-Droid reads
as well); change them there and copy them into the Play Console.

## Once: the app in the Play Console

1. **Create the app:** name as in `title.txt`, default language German,
   app, free.
2. **Play App Signing with the existing key,** so that the build from
   Google Play and the APK from a GitHub release carry the same
   signature and update each other. *Test and release → App integrity →
   Play app signing → Use existing app signing key from Java keystore*,
   download `pepk.jar` and the encryption key offered there, then:

   ```sh
   java -jar pepk.jar --keystore=schplitt-release.p12 --alias=<alias> \
     --output=schplitt-signing-key.zip --include-cert --rsa-aes-encryption \
     --encryption-key-path=encryption_public_key.pem
   ```

   and upload the zip. The release key also signs the uploads, so no
   separate upload key is needed. `ANDROID_APP_CERT_FINGERPRINTS` on the
   server stays the release certificate's fingerprint.
3. **Store listing:** title, short and full description from
   `app/fastlane/metadata/android/de-DE/` and `en-US/`; the 512 × 512 icon,
   a 1024 × 500 feature graphic and at least two phone screenshots.

## App content

| Question | Answer |
|---|---|
| Privacy policy | `https://schplitt.de/datenschutz` |
| Ads | No ads |
| App access | Restricted: an approved review account with a sample group and the server address `https://schplitt.de`; its credentials are kept in the Play Console only |
| Content rating (IARC) | Category *Utility, productivity, communication or other*; users exchange content (entries in shared groups); no violence, sexual content, gambling, purchases or location sharing |
| Target audience | 18 and over |
| News app, government app, health | No |
| Financial features | None (the app records expenses; it moves no money and offers no credit) |
| Account deletion | In the app under *Account*, on the web at `https://schplitt.de/settings` after signing in; what is deleted and what stays in shared groups is in the privacy policy, section 6 |

## Data safety

Collected means sent to the Schplitt server the user signs in to. Data
goes to Google only for push (FCM), which processes it on the
operator's behalf; that is not sharing in Google's sense, and neither is
what members of a group see because a user added it there.

| Data type | Collected | Required | Purpose |
|---|---|---|---|
| Name | Yes | Yes | App functionality, account management |
| Email address | Yes | Yes | App functionality, account management |
| Other financial info (expenses, payments) | Yes | Yes | App functionality |
| Photos (receipts) | Yes | No | App functionality |
| Other user-generated content (descriptions, group names) | Yes | Yes | App functionality |
| Device or other IDs (device ID, push token) | Yes | No | App functionality (notifications) |

- Shared with third parties: no.
- Encrypted in transit: yes (release builds connect over HTTPS only).
- Users can request deletion: yes (see *Account deletion*).
- Location, contacts, app interactions, crash logs, diagnostics: not
  collected. Receipt photos lose their metadata, such as the location,
  before upload.

## A release on Google Play

Every `app-v*` release attaches `schplitt-play.aab`, signed with the
release key and numbered by the commit time (`android.yaml`). Upload it
in the Play Console to the track in question and copy the release notes
from `app/CHANGELOG.md`.

Personal developer accounts reach production only after a closed test
with at least 12 testers who stayed opted in for 14 days in a row.
