// What people enter to split an expense, checked and previewed as the
// server will split it (ADR 0003, ADR 0005).

import type { components } from '#lib/api/schema.js';
import { amountInput, largestRemainder, parseAmount } from '#lib/features/money/money.js';

export type SplitMethod = components['schemas']['SplitMethod'];
export type ShareRequest = components['schemas']['ShareRequest'];

export const SPLIT_METHODS: SplitMethod[] = ['equal', 'shares', 'percent', 'exact'];

/** 100 % in basis points. */
export const HUNDRED_PERCENT = 10_000;

/** Largest weight the server takes (u32). */
const MAX_WEIGHT = 4_294_967_295;

/**
 * Per member in the form: whether they share, what is in their field and
 * whether that value is locked, i.e. kept when the open values are filled.
 */
export type SplitValues = Record<string, SplitField & { on: boolean }>;

/** A participant's field: the text in it and whether it is locked. */
export interface SplitField {
	value: string;
	locked: boolean;
}

/** A member taking part, with the text typed for them (unused for `equal`). */
export interface Participant {
	member: string;
	value: string;
}

export type SplitPreview =
	| { ok: true; shares: Map<string, number>; request: ShareRequest[] }
	| { ok: false; problem: 'no_participants' | 'invalid_value'; members: string[] }
	/** `members` would pay nothing, e.g. as the locked values take everything. */
	| { ok: false; problem: 'zero_value'; members: string[] }
	/** `missing` is what is still open: minor units or basis points, below zero if too much. */
	| { ok: false; problem: 'percent_sum' | 'exact_sum'; missing: number };

/** The whole-number value typed for a member, or null if it does not fit the method. */
export function parseValue(
	method: SplitMethod,
	text: string,
	decimals: number,
	locale: string
): number | null {
	switch (method) {
		case 'equal':
			return null;
		case 'shares': {
			if (!/^\s*\d+\s*$/.test(text)) return null;
			const weight = Number(text);
			return weight >= 1 && weight <= MAX_WEIGHT ? weight : null;
		}
		case 'percent': {
			// Hundredths of a percent are basis points.
			const basisPoints = parseAmount(text, 2, locale);
			return basisPoints !== null && basisPoints <= HUNDRED_PERCENT ? basisPoints : null;
		}
		case 'exact':
			return parseAmount(text, decimals, locale);
	}
}

/**
 * The shares in minor units of the expense's currency and the request's
 * `shares`, or why the input does not split `amount` (minor units).
 */
export function previewSplit(
	method: SplitMethod,
	amount: number,
	participants: Participant[],
	decimals: number,
	locale: string
): SplitPreview {
	if (participants.length === 0) {
		return { ok: false, problem: 'no_participants', members: [] };
	}
	if (method === 'equal') {
		const weighted = participants.map(({ member }) => ({ member, weight: 1 }));
		return done(participants, largestRemainder(amount, weighted), () => null);
	}
	// Fields left empty or at zero count as nothing towards the sum, so the
	// form can say what is still open while people type.
	const values = participants.map(({ value }) => numberOf(method, value, decimals, locale));
	const invalid = participants.filter((_, index) => values[index] === null);
	if (invalid.length > 0) {
		return invalidValues(invalid);
	}
	const numbers = values as number[];
	const sum = numbers.reduce((acc, value) => acc + value, 0);
	if (method === 'percent' && sum !== HUNDRED_PERCENT) {
		return { ok: false, problem: 'percent_sum', missing: HUNDRED_PERCENT - sum };
	}
	if (method === 'exact' && sum !== amount) {
		return { ok: false, problem: 'exact_sum', missing: amount - sum };
	}
	// The server needs a positive value for everyone who shares.
	const zero = participants.filter(({ value }) => isZero(value));
	if (zero.length > 0) {
		return { ok: false, problem: 'zero_value', members: zero.map(({ member }) => member) };
	}
	const empty = participants.filter(({ value }) => value.trim() === '');
	if (empty.length > 0) {
		return invalidValues(empty);
	}
	const valueOf = (index: number) => numbers[index];
	const amounts = method === 'exact' ? numbers : weightedSplit(amount, participants, numbers);
	return done(participants, amounts, valueOf);
}

/** Text that is a zero, such as "0" or "0,00". */
function isZero(text: string): boolean {
	return /^\s*[0.,]*0[0.,]*\s*$/.test(text);
}

/** The value typed, with nothing typed or a zero as 0; null if invalid. */
function numberOf(
	method: SplitMethod,
	text: string,
	decimals: number,
	locale: string
): number | null {
	return text.trim() === '' || isZero(text) ? 0 : parseValue(method, text, decimals, locale);
}

function invalidValues(participants: Participant[]): SplitPreview {
	return { ok: false, problem: 'invalid_value', members: participants.map(({ member }) => member) };
}

function weightedSplit(amount: number, participants: Participant[], weights: number[]): number[] {
	return largestRemainder(
		amount,
		participants.map(({ member }, index) => ({ member, weight: weights[index] }))
	);
}

function done(
	participants: Participant[],
	amounts: number[],
	valueOf: (index: number) => number | null
): SplitPreview {
	return {
		ok: true,
		shares: new Map(participants.map(({ member }, index) => [member, amounts[index]])),
		request: participants.map(({ member }, index) => {
			const value = valueOf(index);
			return value === null ? { memberId: member } : { memberId: member, value };
		})
	};
}

/**
 * `total` in equal whole parts, e.g. 500 for three as 167, 167, 166: the
 * units left over go one each to the first. For prefilling the form; what
 * the server splits by itself follows {@link largestRemainder}.
 */
export function equalParts(total: number, count: number): number[] {
	if (count <= 0) return [];
	const base = Math.floor(total / count);
	const left = total - base * count;
	return Array.from({ length: count }, (_, index) => base + (index < left ? 1 : 0));
}

/**
 * The participants' fields with the open ones filled in: one share each, or
 * equal parts of what the locked values leave of 100 % or of the amount
 * (nothing if they leave nothing). Locked fields stay as they are, empty
 * ones counting as nothing. Open fields stay as well while a locked value
 * does not parse, and for `equal`, which has no values; open amounts are
 * empty while `amount` is unknown.
 */
export function fillOpen(
	method: SplitMethod,
	amount: number | null,
	fields: SplitField[],
	decimals: number,
	locale: string
): string[] {
	const kept = fields.map(({ value }) => value);
	const open = fields.filter(({ locked }) => !locked).length;
	switch (method) {
		case 'equal':
			return kept;
		case 'shares':
			return fields.map(({ value, locked }) => (locked ? value : '1'));
		case 'percent':
		case 'exact': {
			const total = method === 'percent' ? HUNDRED_PERCENT : amount;
			if (total === null) return fields.map(({ value, locked }) => (locked ? value : ''));
			let taken = 0;
			for (const { value, locked } of fields) {
				if (!locked) continue;
				const number = numberOf(method, value, decimals, locale);
				if (number === null) return kept;
				taken += number;
			}
			const parts = equalParts(Math.max(total - taken, 0), open);
			let index = 0;
			return fields.map(({ value, locked }) => {
				if (locked) return value;
				const part = parts[index++];
				return method === 'exact'
					? amountInput(part, decimals, locale)
					: percentInput(part, locale);
			});
		}
	}
}

/** Basis points as typed, without decimals for whole percentages. */
function percentInput(basisPoints: number, locale: string): string {
	return basisPoints % 100 === 0 ? String(basisPoints / 100) : amountInput(basisPoints, 2, locale);
}
