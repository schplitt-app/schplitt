# 3. Money and currencies

- Status: accepted
- Date: 2026-11-29

## Context

Floating point loses cents. Splits must always add up exactly, groups
travel across currencies, and members rarely know an exchange rate.

## Decision

### Amounts

- Amounts are `i64` in the currency's minor unit plus an ISO 4217 code;
  the decimals come from a currency table (JPY 0, EUR 2, KWD 3). Never
  floats.
- Splits distribute rounding remainders with the largest-remainder method,
  so shares always sum to the total.
- Settlement uses net balances and greedily matches debtors with
  creditors, one transfer settling at least one of them: at most n − 1
  transfers, close to the (NP-hard) minimum and predictable. It prefers
  members who were together in an expense or a payment, so nobody is
  asked to pay someone they may never have met: the debtor who knows the
  fewest open creditors goes first (then the larger debt) and pays the
  largest creditor they know. Only when no debtor knows an open creditor
  does the largest debtor pay the largest creditor. Where everyone knows
  everyone, this is the plain largest-with-largest match. Ties go to the
  lower member ID.

### Exchange rates

- Each group has a base currency. An entry in another currency stores the
  rate used (a snapshot) and the converted amount, so later rates never
  change old balances.
- A rate says how many base units one unit of the entry's currency is
  worth: a decimal with at most 10 places, below 10¹⁰
  (`NUMERIC(20, 10)`). Conversion rounds half away from zero. The total is
  converted once and split in the proportions of the original shares.
- The server fetches the ECB reference rates hourly (the last 90 days at
  start and after a failure, retried after ten minutes) into `ecb_rates`.
  `ECB_RATES=off` turns this off.
- An entry without an entered rate gets the ECB rate of its day, or of the
  latest day up to six days before. Otherwise a rate must be entered
  (`exchange_rate_required`). Rates between two non-euro currencies are
  crossed through the euro.
- A rate a member enters always wins. A client sends an entry's rate back
  unchanged; if the entry moves to another day, an ECB rate is replaced by
  that day's.
- `GET /api/v1/exchange-rates` shows the rate before saving.

## Consequences

Members usually enter no rate, and offline entries get the rate of the day
they were spent. A server without internet access keeps working with the
rates it has; a week later foreign entries need a rate by hand.
