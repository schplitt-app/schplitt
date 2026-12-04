// Amounts as integers in minor units (ADR 0003): reading what people type,
// showing amounts, and the server's rules for rates, conversion and splits,
// so previews match what the server stores to the cent.

/** Largest amount the server accepts, in minor units (10^12). */
export const MAX_AMOUNT = 1_000_000_000_000;

const MAX_RATE_DECIMALS = 10;
const MAX_RATE_WHOLE_DIGITS = 10;

/**
 * `minor` as text with `decimals` places and no grouping, e.g. "-12.50";
 * exact, unlike dividing a number.
 */
function decimalText(minor: number, decimals: number): string {
	const sign = minor < 0 ? '-' : '';
	const digits = String(Math.abs(minor)).padStart(decimals + 1, '0');
	if (decimals === 0) return sign + digits;
	return `${sign}${digits.slice(0, -decimals)}.${digits.slice(-decimals)}`;
}

/** "42,50 €" in German, "€42.50" in English. */
export function formatMoney(
	minor: number,
	currency: string,
	decimals: number,
	locale: string
): string {
	const format = new Intl.NumberFormat(locale, {
		style: 'currency',
		currency,
		minimumFractionDigits: decimals,
		maximumFractionDigits: decimals
	});
	// Intl formats decimal strings exactly.
	return format.format(decimalText(minor, decimals) as Intl.StringNumericLiteral);
}

/** The amount as people type it in the locale, e.g. "42,50"; for editing. */
export function amountInput(minor: number, decimals: number, locale: string): string {
	return decimalText(minor, decimals).replace('.', decimalSeparator(locale));
}

export function decimalSeparator(locale: string): string {
	return (
		new Intl.NumberFormat(locale).formatToParts(1.5).find((part) => part.type === 'decimal')
			?.value ?? '.'
	);
}

/**
 * Reads an amount such as "42,50", "1.234,5" or "1,234.50" into minor
 * units. Points and commas both work: with both, the last one separates
 * the decimals; one alone separates them too, unless it is the locale's
 * grouping mark followed by exactly three digits ("1.000" in German).
 * Grouping marks must separate groups of three digits. Null for anything
 * else, more decimals than the currency has (except
 * zeros), zero, or more than {@link MAX_AMOUNT}.
 */
export function parseAmount(input: string, decimals: number, locale: string): number | null {
	const text = input.replace(/[\s\u00a0\u202f']/g, '');
	if (!/^[\d.,]+$/.test(text)) return null;
	const marks = [...text].filter((c) => c === '.' || c === ',');
	let whole = text;
	let fraction = '';
	const last = Math.max(text.lastIndexOf('.'), text.lastIndexOf(','));
	if (marks.length > 0) {
		const mark = text[last];
		const kinds = new Set(marks);
		const grouping = decimalSeparator(locale) === ',' ? '.' : ',';
		const afterLast = text.length - last - 1;
		const onlyGrouping =
			kinds.size === 1 && (marks.length > 1 || (mark === grouping && afterLast === 3));
		if (onlyGrouping) {
			if (!isGrouped(text, mark)) return null;
			whole = text.replaceAll(mark, '');
		} else {
			// Every other mark groups digits, and must be the other kind.
			const head = text.slice(0, last);
			const other = mark === '.' ? ',' : '.';
			if (head.includes(mark) || (head.includes(other) && !isGrouped(head, other))) return null;
			whole = head.replaceAll(other, '');
			fraction = text.slice(last + 1);
		}
	}
	if (whole === '' && fraction === '') return null;
	fraction = fraction.replace(/0+$/, '');
	if (fraction.length > decimals) return null;
	const minor = Number((whole || '0') + fraction.padEnd(decimals, '0'));
	if (!Number.isSafeInteger(minor) || minor <= 0 || minor > MAX_AMOUNT) return null;
	return minor;
}

/** Digits in groups of three after the first, such as "1.234.567"; a typo like "1.000.00" is not. */
function isGrouped(digits: string, mark: string): boolean {
	const [first, ...rest] = digits.split(mark);
	return /^\d{1,3}$/.test(first) && rest.every((group) => /^\d{3}$/.test(group));
}

/**
 * A rate as the server takes it: digits with an optional point, at most
 * 10 decimals and 10 whole digits, above zero. A comma counts as the
 * point. Null if it does not fit.
 */
export function parseRate(input: string): string | null {
	const text = input.trim().replace(',', '.');
	const match = /^(\d+)(?:\.(\d+))?$/.exec(text);
	if (!match) return null;
	const whole = match[1].replace(/^0+/, '');
	const fraction = (match[2] ?? '').replace(/0+$/, '');
	if (whole.length > MAX_RATE_WHOLE_DIGITS || fraction.length > MAX_RATE_DECIMALS) return null;
	if (whole === '' && fraction === '') return null;
	return fraction ? `${whole || '0'}.${fraction}` : whole;
}

/** A rate the server sent, e.g. "0.8950948801", for the locale: "0,8950948801". */
export function rateInput(rate: string, locale: string): string {
	return rate.replace('.', decimalSeparator(locale));
}

/**
 * Converts `minor` units of a currency with `fromDecimals` into one with
 * `toDecimals` at `rate` (a decimal string from {@link parseRate}),
 * rounding half away from zero like the server.
 */
export function convert(
	minor: number,
	rate: string,
	fromDecimals: number,
	toDecimals: number
): number {
	const [whole, fraction = ''] = rate.split('.');
	const mantissa = BigInt(whole + fraction);
	const numerator = BigInt(minor) * mantissa * 10n ** BigInt(toDecimals);
	const denominator = 10n ** BigInt(fraction.length + fromDecimals);
	return Number(divideHalfAway(numerator, denominator));
}

function divideHalfAway(numerator: bigint, denominator: bigint): bigint {
	const quotient = numerator / denominator;
	const remainder = numerator % denominator;
	const abs = remainder < 0n ? -remainder : remainder;
	if (abs * 2n >= denominator) {
		return quotient + (numerator < 0n ? -1n : 1n);
	}
	return quotient;
}

export interface Weighted {
	member: string;
	weight: number;
}

/**
 * Splits `total` in proportion to the weights: everyone gets the floor of
 * their exact share, and the units left over go one each to the largest
 * remainders, ties to the lower member ID, as on the server. Results come
 * in input order.
 */
export function largestRemainder(total: number, weights: Weighted[]): number[] {
	const sum = weights.reduce((acc, { weight }) => acc + BigInt(weight), 0n);
	if (sum === 0n) return weights.map(() => 0);
	const big = BigInt(total);
	const amounts = weights.map(({ weight }) => (big * BigInt(weight)) / sum);
	const order = weights
		.map(({ member, weight }, index) => ({ member, index, rest: (big * BigInt(weight)) % sum }))
		.sort((a, b) => {
			if (a.rest !== b.rest) return a.rest > b.rest ? -1 : 1;
			return a.member < b.member ? -1 : a.member > b.member ? 1 : 0;
		});
	let left = Number(big - amounts.reduce((acc, amount) => acc + amount, 0n));
	for (const { index } of order) {
		if (left <= 0) break;
		amounts[index] += 1n;
		left -= 1;
	}
	return amounts.map(Number);
}
