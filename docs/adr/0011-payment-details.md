# 11. Payment details

- Status: accepted
- Date: 2026-12-11

## Context

Testers settle up by bank transfer, PayPal or Wero and keep asking each
other for an IBAN or a PayPal name. Schplitt knows who owes whom and how
much, but not where to send it. It must not move money itself, and it
must not become a way to send people to fake payment pages.

## Decision

### What a user can save

- Signed-in users can save in their account, each optional:
  - a **PayPal.Me name**: 1–20 letters and digits. Pasting their own
    `paypal.me/<name>` link (with or without `https://`, `www.`, a
    trailing amount or slash) keeps only the name; any other address is
    refused. Schplitt builds the link itself, always
    `https://paypal.me/<name>`, never with an amount: PayPal takes a
    currency only together with an amount, and the open amount changes.
    The account page shows the link once to check, as Schplitt cannot tell
    whether the name exists.
  - an **IBAN**: stored without spaces in capitals, checked by country
    length and the ISO 13616 check digits; shown in groups of four.
    An optional **account holder** (1–70 characters) for when it is not
    the user's own name.
  - a **Wero contact**: a phone number in international form (`+49…`,
    stored as E.164; `00` becomes `+`) or an e-mail address.
- `GET /api/v1/me` returns them, `PATCH /api/v1/me` takes them as
  `paymentDetails`; `null` clears a field. Saving needs a connection. A
  table `payment_details` keyed by user, deleted with the account
  (`ON DELETE CASCADE`); a row with every field empty is deleted.

### Who sees them

- Fetched online only, when shown:
  `GET /api/v1/groups/{groupId}/members/{memberId}/payment-details`. Allowed for current members of the group,
  about another current member with an account; everyone else gets the
  same 404 as for a missing member, also for a member who left (who
  shares nothing any more) and for one without details. Clients keep the
  answer in memory only, never in the offline store, so clearing a field,
  leaving or deleting the account takes effect at once.
- Clients show them only next to a suggested transfer to that member, to
  the member who would pay, with the amount and its currency to copy:
  "PayPal.Me öffnen", "IBAN kopieren", "Wero-Kontakt kopieren". Offline
  they say that payment details need a connection. Nothing else lists
  them.
- Not in group responses, pulls, exports, push messages, the activity log
  or server logs.

### Privacy

- Voluntary, for the user's own request to get paid; shown only to
  current co-members on request. The privacy policy gets a section on it
  (categories, purpose, recipients, deletion: when the field is cleared or
  the account deleted; backups as in ADR 0009). Google Play's data safety
  form lists "Other financial info" as collected, optional.

## Consequences

Paying back takes a tap instead of a chat message. Nothing of it stays on
other devices, so payment details need a connection to show, as paying
does anyway. A typo in a PayPal.Me name sends people to a stranger's page:
only the preview guards against it. A member who left while still owed
money has to be asked directly.
