# Schplitt's mark

![The mark](mark.svg)

A coin split along a slanted axis into two halves shifted against each
other, with an S cut out of it. The cut runs through the S as well, so
the gap doubles as the stroke of a dollar sign. The second half is
lighter: the shares of the others.

Beside the name, the mark takes the primary colour the person picked;
the name stays in the text colour (Bricolage Grotesque, weight 800,
width 75 %). Where the colour someone picked is unknown (favicon,
launcher icon, Keycloak, notifications), the mark uses the default
primary colour, jade.

## Files

One script makes every file from the same geometry:

```sh
cd web && pnpm logo:generate
```

| File | Use |
|---|---|
| `docs/brand/mark.svg` | the mark in jade, for documents |
| `web/src/lib/features/brand/mark.ts` | paths for `Mark.svelte` |
| `web/src/lib/assets/favicon.svg`, `apple-touch-icon.png` | web app icons |
| `app/lib/core/brand/mark_geometry.dart` | geometry for `SchplittMark` |
| `app/android/app/src/main/res/drawable/ic_launcher_*.xml`, `mipmap-*/ic_launcher.png` | launcher icon (adaptive, themed, and PNGs for Android 7) |
| `app/android/app/src/main/res/drawable/ic_notification.xml` | status bar icon |
| `deploy/examples/keycloak/themes/schplitt/login/resources/img/` | Keycloak's login page |
| `app/fastlane/metadata/android/*/images/icon.png`, `featureGraphic.png` | Google Play's icon and feature graphic |

To change the shape, change the constants at the top of
`web/scripts/generate-logo.js` and run it again. It draws the S as a
polygon cut out with the even-odd rule, as Android's vector drawables
have no masks, and renders the PNGs with Playwright's Chromium.
