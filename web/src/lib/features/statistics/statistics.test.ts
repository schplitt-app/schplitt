import { describe, expect, it } from 'vitest';

import {
	MAX_WIDEN_MONTHS,
	NO_STATISTICS_FILTER,
	axisMoney,
	isPeriod,
	narrowsExpenses,
	fillMonths,
	monthLabel,
	percentOf,
	periodOf,
	periodRange,
	statisticsFilterFromParams,
	statisticsFilterToParams,
	type MonthSum
} from './statistics.js';

const TODAY = '2026-11-15';

function month(month: string, amount: number): MonthSum {
	return { month, amount, categories: [{ categoryId: null, amount }] };
}

describe('statistics filter in the URL', () => {
	it('keeps only what is set', () => {
		expect(statisticsFilterToParams(NO_STATISTICS_FILTER).toString()).toBe('');
		const filter = { member: 'b', from: '2026-01-01', to: '', category: 'none' };
		const params = statisticsFilterToParams(filter);
		expect(params.toString()).toBe('member=b&from=2026-01-01&category=none');
		expect(statisticsFilterFromParams(params)).toEqual(filter);
	});
});

describe('periodRange', () => {
	it('gives the days of each offered period', () => {
		expect(periodRange('all', TODAY)).toEqual({ from: '', to: '' });
		expect(periodRange('this-month', TODAY)).toEqual({ from: '2026-11-01', to: '' });
		expect(periodRange('last-month', TODAY)).toEqual({ from: '2026-10-01', to: '2026-10-31' });
		expect(periodRange('this-year', TODAY)).toEqual({ from: '2026-01-01', to: '' });
		expect(periodRange('last-year', TODAY)).toEqual({ from: '2025-01-01', to: '2025-12-31' });
		expect(periodRange('last-12-months', TODAY)).toEqual({ from: '2025-12-01', to: '' });
	});

	it('crosses the turn of the year', () => {
		expect(periodRange('last-month', '2027-01-10')).toEqual({
			from: '2026-12-01',
			to: '2026-12-31'
		});
		expect(periodRange('last-month', '2028-03-01').to).toBe('2028-02-29');
		expect(periodRange('last-12-months', '2026-12-31')).toEqual({ from: '2026-01-01', to: '' });
	});
});

describe('isPeriod', () => {
	it('tells periods with the same dates apart only by what was picked', () => {
		const january = '2027-01-20';
		const thisYear = periodRange('this-year', january);
		expect(isPeriod(thisYear, 'this-year', january)).toBe(true);
		expect(isPeriod(thisYear, 'this-month', january)).toBe(true);
		expect(periodOf(thisYear, january)).toBe('this-month');
	});
});

describe('periodOf', () => {
	it('recognises an offered period and calls other dates custom', () => {
		expect(periodOf({ from: '', to: '' }, TODAY)).toBe('all');
		expect(periodOf({ from: '2026-10-01', to: '2026-10-31' }, TODAY)).toBe('last-month');
		expect(periodOf({ from: '2026-10-02', to: '2026-10-31' }, TODAY)).toBe('custom');
		expect(periodOf({ from: '', to: '2026-10-31' }, TODAY)).toBe('custom');
	});
});

describe('fillMonths', () => {
	it('adds the months without spending between the first and the last', () => {
		const filled = fillMonths(
			[month('2026-10', 500), month('2027-01', 300)],
			NO_STATISTICS_FILTER,
			TODAY
		);
		expect(filled.map((sum) => [sum.month, sum.amount])).toEqual([
			['2026-10', 500],
			['2026-11', 0],
			['2026-12', 0],
			['2027-01', 300]
		]);
		expect(filled[1].categories).toEqual([]);
	});

	it('widens to the period, but not past the current month', () => {
		const filled = fillMonths(
			[month('2026-09', 500)],
			{ from: '2026-07-14', to: '2027-03-31' },
			TODAY
		);
		expect(filled.map((sum) => sum.month)).toEqual([
			'2026-07',
			'2026-08',
			'2026-09',
			'2026-10',
			'2026-11'
		]);
	});

	it('keeps months in the future that have spending', () => {
		const filled = fillMonths([month('2027-02', 100)], { from: '2026-12-01', to: '' }, TODAY);
		expect(filled.map((sum) => sum.month)).toEqual(['2026-12', '2027-01', '2027-02']);
	});

	it('runs an open period on to the current month', () => {
		const filled = fillMonths([month('2026-08', 100)], { from: '2026-01-01', to: '' }, TODAY);
		expect(filled.map((sum) => sum.month).slice(-4)).toEqual([
			'2026-08',
			'2026-09',
			'2026-10',
			'2026-11'
		]);
		expect(filled).toHaveLength(11);
	});

	it('widens at most a year each way, whatever year is typed', () => {
		const filled = fillMonths([month('2026-10', 100)], { from: '1026-01-01', to: '' }, TODAY);
		expect(filled).toHaveLength(MAX_WIDEN_MONTHS + 2);
		expect(filled[0].month).toBe('2025-10');
		expect(
			fillMonths([month('0202-10', 100)], { from: '0002-10-05', to: '' }, TODAY)[0].month
		).toBe('0201-10');
	});

	it('has nothing to fill without spending or an open period', () => {
		expect(fillMonths([], NO_STATISTICS_FILTER, TODAY)).toEqual([]);
		expect(fillMonths([], { from: '2026-11-01', to: '' }, TODAY)).toEqual([]);
	});
});

describe('labels', () => {
	it('names months in the locale', () => {
		expect(monthLabel('2026-11', 'de')).toBe('November 2026');
		expect(monthLabel('2026-11', 'en', true)).toBe('Nov 26');
	});

	it('gives shares in whole percent, and a sliver as less than one', () => {
		expect(percentOf(380, 1000, 'de')).toBe('38\u00a0%');
		expect(percentOf(1, 1000, 'en')).toBe('<1%');
		expect(percentOf(0, 0, 'en')).toBe('0%');
	});
});

describe('axisMoney', () => {
	it('drops the cents of whole amounts, but never rounds', () => {
		expect(axisMoney(25000, 'EUR', 2, 'de')).toBe('250\u00a0€');
		expect(axisMoney(1250, 'EUR', 2, 'de')).toBe('12,50\u00a0€');
		expect(axisMoney(3000, 'JPY', 0, 'en')).toBe('¥3,000');
		expect(axisMoney(0.2, 'EUR', 2, 'de')).toBe('');
	});
});

describe('narrowsExpenses', () => {
	it('counts dates and category, not whose share', () => {
		expect(narrowsExpenses({ ...NO_STATISTICS_FILTER, member: 'b' })).toBe(false);
		expect(narrowsExpenses({ ...NO_STATISTICS_FILTER, category: 'none' })).toBe(true);
		expect(narrowsExpenses({ ...NO_STATISTICS_FILTER, to: '2026-01-31' })).toBe(true);
	});
});
