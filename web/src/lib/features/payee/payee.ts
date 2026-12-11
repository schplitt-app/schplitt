// Where users want to be paid back (ADR 0011): saved in the profile, read
// for a co-member only when shown and kept in memory only. The server
// checks every value again; these checks only spare a round trip.

import { api, ApiError, unwrap } from '#lib/api/client.js';
import type { components } from '#lib/api/schema.js';
import type { CurrentUser } from '#lib/features/session/current-user.js';

export type PaymentDetails = components['schemas']['PaymentDetailsResponse'];
export type PaymentDetailsInput = components['schemas']['PaymentDetailsRequest'];

/** Nothing saved, as servers before 0.1.0-rc.10 imply. */
export const NO_PAYMENT_DETAILS: PaymentDetails = {
	paypalMe: null,
	paypalMeLink: null,
	iban: null,
	accountHolder: null,
	wero: null
};

/** Whether any way to pay is saved. */
export function hasPaymentDetails(details: PaymentDetails): boolean {
	return details.paypalMe !== null || details.iban !== null || details.wero !== null;
}

/**
 * The PayPal.Me name in `input`: a name, or the user's own
 * `paypal.me/<name>` link, of which only the name counts. `null` for
 * anything else, such as another address.
 */
export function paypalMeName(input: string): string | null {
	const text = input.trim();
	let name = text;
	if (/[/.]/.test(text)) {
		const match = /^(?:https?:\/\/)?(?:www\.)?paypal\.me\/([^/?#]*)/i.exec(text);
		if (!match) return null;
		name = match[1];
	}
	return /^[A-Za-z0-9]{1,20}$/.test(name) ? name : null;
}

/** The link Schplitt builds for a name, never with an amount. */
export function paypalMeLink(name: string): string {
	return `https://paypal.me/${name}`;
}

const IBAN_LENGTHS: Record<string, number> = {
	NO: 15,
	BE: 16,
	DK: 18,
	FI: 18,
	FO: 18,
	GL: 18,
	NL: 18,
	SD: 18,
	MK: 19,
	SI: 19,
	AT: 20,
	BA: 20,
	EE: 20,
	KZ: 20,
	LT: 20,
	LU: 20,
	XK: 20,
	CH: 21,
	CR: 21,
	HR: 21,
	LI: 21,
	LV: 21,
	BG: 22,
	BH: 22,
	DE: 22,
	GB: 22,
	GE: 22,
	IE: 22,
	ME: 22,
	RS: 22,
	VA: 22,
	AE: 23,
	GI: 23,
	IL: 23,
	IQ: 23,
	OM: 23,
	TL: 23,
	AD: 24,
	CZ: 24,
	ES: 24,
	MD: 24,
	PK: 24,
	RO: 24,
	SA: 24,
	SE: 24,
	SK: 24,
	TN: 24,
	VG: 24,
	LY: 25,
	PT: 25,
	ST: 25,
	IS: 26,
	TR: 26,
	FR: 27,
	GR: 27,
	IT: 27,
	MC: 27,
	MR: 27,
	SM: 27,
	AL: 28,
	AZ: 28,
	BY: 28,
	CY: 28,
	DO: 28,
	GT: 28,
	HU: 28,
	LB: 28,
	PL: 28,
	SV: 28,
	BR: 29,
	EG: 29,
	PS: 29,
	QA: 29,
	UA: 29,
	JO: 30,
	KW: 30,
	MU: 30,
	MT: 31,
	SC: 31,
	LC: 32,
	RU: 33
};

/**
 * The IBAN in its electronic form if it fits its country's length and its
 * check digits (ISO 13616), else `null`.
 */
export function normalizeIban(input: string): string | null {
	const iban = input.replace(/\s/g, '').toUpperCase();
	if (!/^[A-Z]{2}[0-9]{2}[A-Z0-9]+$/.test(iban)) return null;
	if (IBAN_LENGTHS[iban.slice(0, 2)] !== iban.length) return null;
	let remainder = 0;
	for (const char of iban.slice(4) + iban.slice(0, 4)) {
		const value = parseInt(char, 36);
		remainder = (remainder * (value < 10 ? 10 : 100) + value) % 97;
	}
	return remainder === 1 ? iban : null;
}

/** An IBAN in groups of four, as people read it. */
export function formatIban(iban: string): string {
	return iban.replace(/(.{4})(?=.)/g, '$1 ');
}

/**
 * A Wero contact as the server stores it: a phone number starting with `+`
 * or `00` becomes `+` and digits; anything with an `@` is an e-mail
 * address. `null` if it is neither.
 */
export function normalizeWero(input: string): string | null {
	const text = input.trim();
	if (text.includes('@')) {
		const valid = text.length <= 254 && /^[^@\s]+@[^@\s.]+(\.[^@\s.]+)+$/.test(text);
		return valid ? text : null;
	}
	const rest = text.startsWith('+') ? text.slice(1) : text.startsWith('00') ? text.slice(2) : null;
	if (rest === null || /[^0-9 \-./()]/.test(rest)) return null;
	// "+49 (0)170 …": the national trunk zero is not part of the number.
	const digits = rest.replace('(0)', '').replace(/\D/g, '');
	return digits.length >= 7 && digits.length <= 15 && !digits.startsWith('0') ? `+${digits}` : null;
}

/** Saves the user's payment details, replacing what was saved. */
export async function savePaymentDetails(details: PaymentDetailsInput): Promise<CurrentUser> {
	return unwrap(await api().PATCH('/api/v1/me', { body: { paymentDetails: details } }));
}

/**
 * Where a co-member wants to be paid back; `null` if they saved nothing,
 * left or have no account. Throws for other failures, such as no
 * connection. The caller keeps it in memory only (ADR 0011).
 */
export async function fetchPaymentDetails(
	groupId: string,
	memberId: string
): Promise<PaymentDetails | null> {
	try {
		return unwrap(
			await api().GET('/api/v1/groups/{groupId}/members/{memberId}/payment-details', {
				params: { path: { groupId, memberId } },
				cache: 'no-store'
			})
		);
	} catch (cause) {
		if (cause instanceof ApiError && cause.status === 404) return null;
		throw cause;
	}
}
