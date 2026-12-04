// Where a group's money went, by category, month and member (ADR 0006).

import { api, unwrap } from '#lib/api/client.js';
import type { components } from '#lib/api/schema.js';
import { utcDay } from '#lib/features/entries/dates.js';
import { formatMoney } from '#lib/features/money/money.js';

export type Statistics = components['schemas']['StatisticsResponse'];
export type MonthSum = components['schemas']['MonthSumResponse'];

/** The filters, as in the page's URL; empty strings mean "any". */
export interface StatisticsFilter {
	/** A member's ID to count only their shares and what they paid; empty for the whole group. */
	member: string;
	/** ISO dates, both included. */
	from: string;
	to: string;
	/** A category's ID, or `none` for expenses without one. */
	category: string;
}

export const NO_STATISTICS_FILTER: StatisticsFilter = {
	member: '',
	from: '',
	to: '',
	category: ''
};

export function statisticsFilterFromParams(params: URLSearchParams): StatisticsFilter {
	return {
		member: params.get('member') ?? '',
		from: params.get('from') ?? '',
		to: params.get('to') ?? '',
		category: params.get('category') ?? ''
	};
}

/** The filters that are set, as query parameters for the URL. */
export function statisticsFilterToParams(filter: StatisticsFilter): URLSearchParams {
	const params = new URLSearchParams();
	for (const key of ['member', 'from', 'to', 'category'] as const) {
		if (filter[key]) params.set(key, filter[key]);
	}
	return params;
}

/** The sums for the filter. */
export async function getStatistics(
	groupId: string,
	filter: StatisticsFilter,
	fetcher: typeof fetch = fetch
): Promise<Statistics> {
	return unwrap(
		await api(fetcher).GET('/api/v1/groups/{groupId}/statistics', {
			params: {
				path: { groupId },
				query: {
					from: filter.from || undefined,
					to: filter.to || undefined,
					category: filter.category || undefined,
					member: filter.member || undefined
				}
			}
		})
	);
}

/** The periods offered first; anything else is chosen by its dates. */
export const PERIODS = [
	'all',
	'this-month',
	'last-month',
	'this-year',
	'last-year',
	'last-12-months'
] as const;
export type Period = (typeof PERIODS)[number] | 'custom';

function pad(value: number): string {
	return String(value).padStart(2, '0');
}

/** The last day of a month; `month` counts from 1. */
function lastDay(year: number, month: number): number {
	return utcDay(year, month + 1, 0).getUTCDate();
}

/** The first and last day of a period, seen from `today` (ISO); open ends are empty. */
export function periodRange(period: Exclude<Period, 'custom'>, today: string) {
	const [year, month] = today.split('-').map(Number);
	switch (period) {
		case 'all':
			return { from: '', to: '' };
		case 'this-month':
			return { from: `${year}-${pad(month)}-01`, to: '' };
		case 'last-month': {
			const [y, m] = month === 1 ? [year - 1, 12] : [year, month - 1];
			return { from: `${y}-${pad(m)}-01`, to: `${y}-${pad(m)}-${pad(lastDay(y, m))}` };
		}
		case 'this-year':
			return { from: `${year}-01-01`, to: '' };
		case 'last-year':
			return { from: `${year - 1}-01-01`, to: `${year - 1}-12-31` };
		case 'last-12-months': {
			// This month and the eleven before it.
			const [y, m] = month === 12 ? [year, 1] : [year - 1, month + 1];
			return { from: `${y}-${pad(m)}-01`, to: '' };
		}
	}
}

/** Whether the dates are those of the offered period. */
export function isPeriod(
	filter: Pick<StatisticsFilter, 'from' | 'to'>,
	period: Exclude<Period, 'custom'>,
	today: string
): boolean {
	const range = periodRange(period, today);
	return range.from === filter.from && range.to === filter.to;
}

/**
 * The first offered period the dates are, or `custom`. Some periods have
 * the same dates on some days (this month and this year in January), so
 * a period the user picked wins over this guess.
 */
export function periodOf(filter: Pick<StatisticsFilter, 'from' | 'to'>, today: string): Period {
	return PERIODS.find((period) => isPeriod(filter, period, today)) ?? 'custom';
}

/** Whether the filter narrows the expenses; a member only changes what counts. */
export function narrowsExpenses(filter: StatisticsFilter): boolean {
	return Boolean(filter.from || filter.to || filter.category);
}

/** Months as numbers, so ranges are simple: "2026-11" is 2026 × 12 + 10. */
function monthIndex(month: string): number {
	const [year, number] = month.split('-').map(Number);
	return year * 12 + number - 1;
}

function monthKey(index: number): string {
	return `${String(Math.floor(index / 12)).padStart(4, '0')}-${pad((index % 12) + 1)}`;
}

/** How far the chosen period may widen the months with spending, each way. */
export const MAX_WIDEN_MONTHS = 12;

/**
 * Every month from the first with spending to the last, with the server's
 * sums and nothing for months it left out. A chosen period widens the
 * range to its start and to its end (or the current month for an open
 * end), never past the current month and at most {@link MAX_WIDEN_MONTHS}
 * each way, so a mistyped year draws no endless row of empty months.
 */
export function fillMonths(
	months: MonthSum[],
	period: Pick<StatisticsFilter, 'from' | 'to'>,
	today: string
): MonthSum[] {
	const firstSum = months[0];
	const lastSum = months.at(-1);
	if (!firstSum || !lastSum) return [];
	const current = monthIndex(today.slice(0, 7));
	let first = monthIndex(firstSum.month);
	let last = monthIndex(lastSum.month);
	if (period.from) {
		first = Math.max(
			Math.min(first, monthIndex(period.from.slice(0, 7))),
			first - MAX_WIDEN_MONTHS
		);
	}
	if (period.from || period.to) {
		const end = period.to ? Math.min(monthIndex(period.to.slice(0, 7)), current) : current;
		last = Math.min(Math.max(last, end), last + MAX_WIDEN_MONTHS);
	}
	const byMonth = new Map(months.map((sum) => [sum.month, sum]));
	const filled: MonthSum[] = [];
	for (let index = first; index <= last; index++) {
		const month = monthKey(index);
		filled.push(byMonth.get(month) ?? { month, amount: 0, categories: [] });
	}
	return filled;
}

const monthFormats = new Map<string, Intl.DateTimeFormat>();

/** "Nov. 26" when `short`, otherwise "November 2026". */
export function monthLabel(month: string, locale: string, short = false): string {
	const key = `${locale}|${short}`;
	let format = monthFormats.get(key);
	if (!format) {
		format = new Intl.DateTimeFormat(locale, {
			month: short ? 'short' : 'long',
			year: short ? '2-digit' : 'numeric',
			timeZone: 'UTC'
		});
		monthFormats.set(key, format);
	}
	const [year, number] = month.split('-').map(Number);
	return format.format(utcDay(year, number, 1));
}

/**
 * An axis tick: "250 €" for whole amounts, "12,50 €" otherwise. Exact,
 * since only integers are divided.
 */
export function axisMoney(minor: number, currency: string, decimals: number, locale: string) {
	// A scale over a few cents also ticks between them; those get no label.
	if (!Number.isInteger(minor)) return '';
	const factor = 10 ** decimals;
	if (minor % factor !== 0) return formatMoney(minor, currency, decimals, locale);
	return new Intl.NumberFormat(locale, {
		style: 'currency',
		currency,
		maximumFractionDigits: 0
	}).format(minor / factor);
}

/** The part of `total` in whole percent, e.g. "38 %"; "<1 %" for a sliver. */
export function percentOf(amount: number, total: number, locale: string): string {
	const format = new Intl.NumberFormat(locale, { style: 'percent', maximumFractionDigits: 0 });
	if (total <= 0) return format.format(0);
	const share = amount / total;
	return share > 0 && share < 0.005 ? `<${format.format(0.01)}` : format.format(share);
}
