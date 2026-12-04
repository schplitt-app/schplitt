// The currencies the server accepts, with their decimals (ADR 0003).

import { api, unwrap } from '#lib/api/client.js';
import type { components } from '#lib/api/schema.js';

export type Currency = components['schemas']['CurrencyResponse'];

let cached: Promise<Currency[]> | undefined;

/** All currencies, ordered by code; asked once per page load. */
export function listCurrencies(): Promise<Currency[]> {
	cached ??= api()
		.GET('/api/v1/currencies')
		.then(unwrap)
		.catch((error: unknown) => {
			// Ask again next time instead of keeping the failure.
			cached = undefined;
			throw error;
		});
	return cached;
}

const displayNames = new Map<string, Intl.DisplayNames>();

/** The currency's name in the locale, e.g. "Euro"; the code if the browser has none. */
export function currencyName(code: string, locale: string): string {
	let names = displayNames.get(locale);
	if (!names) {
		names = new Intl.DisplayNames(locale, { type: 'currency' });
		displayNames.set(locale, names);
	}
	try {
		return names.of(code) ?? code;
	} catch {
		// Not a well-formed code.
		return code;
	}
}

/** "EUR – Euro", for choosing a currency. */
export function currencyLabel(code: string, locale: string): string {
	const name = currencyName(code, locale);
	return name === code ? code : `${code} – ${name}`;
}

/** The currency's decimals from the server's list; 2 for codes it does not list. */
export function decimalsOf(currencies: Currency[], code: string): number {
	return currencies.find((currency) => currency.code === code)?.minorUnits ?? 2;
}
