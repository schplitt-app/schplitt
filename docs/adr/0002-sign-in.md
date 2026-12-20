# 2. Sign-in

- Status: accepted
- Date: 2026-11-29

## Context

Storing passwords, resets, 2FA and passkeys is a large security surface,
and self-hosters often run an identity provider already. Schplitt must work
with any OpenID Connect provider, from Keycloak to small ones like Rauthy.

## Decision

### Provider

- Schplitt stores no passwords. It is an OIDC relying party; users are
  created on first sign-in, keyed by `(iss, sub)`.
- Any provider works whose tokens are JWTs signed with RS256, RS384, RS512
  (RSA), ES256 (P-256), ES384 (P-384) or EdDSA (Ed25519). A token's `alg`
  must fit the key its `kid` names; `none` and HMAC are refused.
- `deploy/compose.yaml` ships no provider. `deploy/examples/rauthy` and
  `deploy/examples/keycloak` are separate Compose projects that set up
  Schplitt's clients on every start. Both are reached through the reverse
  proxy by their public address. The development stack uses Keycloak.
- `schplitt check-idp [issuer]` reads the provider's discovery document
  and keys and lists what is missing, optional, or to check by hand.
- Keycloak gets a folder theme (`deploy/examples/keycloak/themes/schplitt`):
  it inherits `keycloak.v2` and adds only CSS, Schplitt's font and name, an
  e-mail frame, and German texts that say "du".
  `deploy/examples/keycloak/check-theme.sh` lists formal texts a new
  Keycloak version adds.
- Sign-in with other accounts, such as Google, is the provider's
  business (Keycloak: identity brokering, `GOOGLE_SIGN_IN` in the
  example). Schplitt sees only the provider's account.

### Account security

- Passwords, passkeys, authenticator apps (TOTP) and the e-mail address
  belong to the provider. Schplitt's settings lead there for each, under
  "Security": `OIDC_ADD_PASSKEY_PARAMS`, `OIDC_CHANGE_PASSWORD_PARAMS`,
  `OIDC_CHANGE_EMAIL_PARAMS` and `OIDC_ADD_TOTP_PARAMS` hold what the
  provider needs in the authorization request (Keycloak: `kc_action=…`).
  Empty, it is not offered. Other providers have no such requests, so
  `OIDC_ACCOUNT_URL` can name their account page, which "Security" links.
- Web: `GET /api/v1/auth/add-passkey`, `change-password`, `change-email`
  and `add-totp` start the attempt. App: it reads the parameters from
  `GET /api/v1/auth-config`. Both **keep the session** and use the returned
  ID token only to compare accounts: the browser may be signed in at the
  provider with another account, which was changed then, and the user is
  told so. The result comes from Keycloak's `kc_action_status`; another
  provider's would need support here.
- `GET /api/v1/me/passkeys` and `GET /api/v1/me/sign-in-methods` (is there
  a password, which authenticator apps) come from Keycloak's admin API,
  with the service account that deletes accounts (ADR 0004). Deleting goes
  through the provider too (`kc_action=delete_credential:<id>`): it asks
  first, may want a fresh sign-in, and refuses what belongs to others, so
  a stolen Schplitt session alone deletes none. Without access to the
  admin API, the settings say that the lists cannot be read.
- **Keycloak's account page is off** in the example (client
  `account-console`): "Security" offers what people need there, in
  Schplitt's look. The client `account` stays, as its roles let users link
  accounts. What went to another account is deleted by signing in to
  Schplitt with that one.
- **A lost phone** is signed out by changing the password with Keycloak's
  "Sign out from other devices": it ends the app's `offline_access`
  sessions too, the app's own included when started there. Keycloak does
  not preselect it, so the settings say so.
- **E-mail address:** Keycloak has the new one confirmed by mail before it
  counts, which the realm ties to e-mail being set up: the address
  decides who is an admin (`ADMIN_EMAILS`, ADR 0004), and Schplitt takes
  only confirmed ones. Until then Keycloak asks for the address at every
  new sign-in; entering the current one ends that. Running sessions go on.
- Accounts that came from another provider, such as Google, have no
  password and can set one. Authenticator apps protect only the sign-in
  with a password.
- **Linked accounts:** `GET /api/v1/me/linked-accounts` lists the login
  providers that are on in Keycloak, such as Google, with the user's
  account there (role `view-identity-providers`). Linking goes through
  Keycloak (`kc_action=idp_link:<alias>`), which asks first. Keycloak has
  no such request for unlinking, so the server does it through the admin
  API, with the same safeguards: only after a sign-in at the provider at
  most five minutes ago (`max_age=300`, and the server checks `auth_time`
  itself; a provider that sends none unlinks nothing), only for the
  session's own account, and never the only way to sign in (409
  `last_sign_in_method`). The web app posts a form to
  `/api/v1/auth/unlink-account`, as nobody asks after that, which takes
  it only from its own origin, even without a session cookie (another
  site's form comes without); the app sends
  the fresh access token to `DELETE /api/v1/me/linked-accounts/{provider}`.
  Providers that cannot be used to sign in (link only, hidden on the
  login page) are left out. With `SELF_REGISTRATION=false` the example
  links an account with the same address again at its next sign-in, as it
  trusts the provider's addresses.
- In the app the user signs in once more before each change, with the
  address filled in (`login_hint`): Keycloak keeps no browser session for
  a sign-in with `offline_access`. This stays, as leaving it out would let
  the server sign in anyone at the provider, or need an extension of
  Keycloak.
- Accounts still start with a password or Google, the way back in when a
  device is lost.

### Audience

A hostile server can name another deployment's provider and replay the
tokens it receives. So the audience of access tokens is the server's
`PUBLIC_URL` (`OIDC_AUDIENCE` defaults to it), and **the app sends a token
only to the server its `aud` names**, checked after sign-in and every
refresh. Providers set `PUBLIC_URL` as a fixed audience (Keycloak: mapper,
Rauthy: `default_aud`); providers with resource indicators (RFC 8707) get
it from the app with `OIDC_RESOURCE_INDICATOR=on`. A provider that can do
neither cannot be used.

### Web

- The server is a backend-for-frontend and a confidential client: code flow
  with PKCE (S256), `state` and `nonce`. The SPA never sees tokens.
- The sign-in attempt lives in a 10-minute httpOnly cookie named after the
  state, not in the database.
- Sessions are rows in `web_sessions`; the cookie holds a random 256-bit
  token, the table its SHA-256 hash. A session ends after 7 days unused or
  30 days after sign-in. Only the ID token is kept (for `id_token_hint`).
- Cookies are `HttpOnly`, `SameSite=Lax`, and over HTTPS `Secure` with the
  `__Host-` prefix.
- CSRF: requests with the session cookie and a method other than GET, HEAD
  or OPTIONS need `Origin` = `PUBLIC_URL` (or `Sec-Fetch-Site:
  same-origin`), else 403. GET handlers never change anything.
- Signing out deletes the session and calls the provider's end-session
  endpoint. Back-channel logout (`POST /api/v1/auth/backchannel-logout`)
  ends the web sessions of the provider session named by `sid`, or all of
  a user's sessions if only `sub` is given.

### App

- The user enters only the server's address. `GET /api/v1/auth-config`
  names issuer, client ID (`OIDC_APP_CLIENT_ID`) and scopes
  (`OIDC_APP_SCOPES`); the rest comes from the discovery document.
- Code flow with PKCE in the system browser, redirect
  `de.schepel.schplitt://oauth`. `offline_access` keeps users signed in.
- Tokens live in the Android Keystore or iOS Keychain; Android backups
  are off. The app refreshes shortly before expiry and once after a 401.
- Signing out forgets the tokens, revokes the refresh token (RFC 7009) and
  ends the provider's browser session.

## Consequences

- Self-hosters must run a provider; the examples make that one command.
- The app works only under the server's `PUBLIC_URL`, not a second name.
- Deleting the account at the provider is automatic only with Keycloak
  (ADR 0004); with others users delete it themselves.
- A stolen phone stays signed in until the password is changed as above.
