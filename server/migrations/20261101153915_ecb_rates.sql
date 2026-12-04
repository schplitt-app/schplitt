-- The European Central Bank's euro reference rates (ADR 0017), which the
-- server fetches regularly. An expense or payment in a foreign currency
-- without an entered rate gets the rate of its day from here; it keeps a
-- copy, so rates changing here never change an entry.
--
-- * per_euro is how many units of currency one euro buys. Rates between
--   two other currencies are crossed through the euro, so the euro itself
--   has no row.
-- * Rates have the same limits as those stored with an entry (ADR 0005).
-- * The primary key serves the lookup: the latest day on or before an
--   entry's day per currency.

CREATE TABLE ecb_rates (
    currency   text        NOT NULL CHECK (currency ~ '^[A-Z]{3}$' AND currency <> 'EUR'),
    day        date        NOT NULL,
    per_euro   numeric     NOT NULL CHECK (per_euro > 0 AND per_euro < 1e10
                                           AND scale(per_euro) <= 10),
    created_at timestamptz NOT NULL DEFAULT now(),
    updated_at timestamptz NOT NULL DEFAULT now(),
    PRIMARY KEY (currency, day)
);
