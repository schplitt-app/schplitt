// The ECB reference rate an entry in a foreign currency would get (ADR 0003).

import { ApiError, api, unwrap } from '#lib/api/client.js';
import type { components } from '#lib/api/schema.js';
import { parseRate } from '#lib/features/money/money.js';

export type ExchangeRate = components['schemas']['ExchangeRateResponse'];

/**
 * The rate of `from` in `to` on `date`, or null if the server has none
 * near that day, so a member has to enter one.
 */
export async function getExchangeRate(
	from: string,
	to: string,
	date: string
): Promise<ExchangeRate | null> {
	try {
		return unwrap(
			await api().GET('/api/v1/exchange-rates', { params: { query: { from, to, date } } })
		);
	} catch (error) {
		if (error instanceof ApiError && error.status === 404) {
			return null;
		}
		throw error;
	}
}

/** What the server says about the ECB rate for the entry's currency and day. */
export type EcbLookup =
	| { status: 'idle' }
	| { status: 'loading' }
	| { status: 'found'; rate: ExchangeRate }
	| { status: 'none' }
	| { status: 'failed' };

/** The rate an entry being edited had when it was loaded. */
export interface StoredRate {
	currency: string;
	date: string;
	rate: string;
	source: 'ecb' | 'manual';
}

/** The rate an expense or payment was saved with, if it is in a foreign currency. */
export function storedRate(
	entry: {
		currency: string;
		exchangeRate?: string | null;
		rateSource?: 'ecb' | 'manual' | null;
	},
	date: string
): StoredRate | null {
	return entry.exchangeRate && entry.rateSource
		? { currency: entry.currency, date, rate: entry.exchangeRate, source: entry.rateSource }
		: null;
}

export interface RateInput {
	from: string;
	to: string;
	date: string;
	/** The member wants to enter a rate. */
	manual: boolean;
	/** The rate typed, if any. */
	text: string;
	ecb: EcbLookup;
	stored?: StoredRate | null;
}

/** Whether the member has to type a rate: they chose to, or there is no ECB rate. */
export function needsTypedRate(input: Pick<RateInput, 'manual' | 'ecb'>): boolean {
	return input.manual || input.ecb.status === 'none' || input.ecb.status === 'failed';
}

/**
 * The `exchangeRate` to send, or `ok: false` while a typed rate is
 * missing or malformed. In the base currency there is none. Otherwise
 * null lets the server take the ECB rate of the day; an edited entry
 * sends its stored ECB rate back while currency and day stay, so the
 * server keeps it (ADR 0003).
 */
export function rateToSend(input: RateInput): { ok: true; rate: string | null } | { ok: false } {
	if (input.from === input.to) {
		return { ok: true, rate: null };
	}
	if (needsTypedRate(input)) {
		const rate = parseRate(input.text);
		return rate ? { ok: true, rate } : { ok: false };
	}
	const stored = input.stored;
	if (stored?.source === 'ecb' && stored.currency === input.from && stored.date === input.date) {
		return { ok: true, rate: stored.rate };
	}
	return { ok: true, rate: null };
}
