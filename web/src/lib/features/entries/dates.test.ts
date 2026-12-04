import { describe, expect, it } from 'vitest';

import { dayLabel, isIsoDate, shortDate, today, withPeriodEnd } from './dates';

describe('today', () => {
	it('is the local day', () => {
		expect(today(new Date(2026, 0, 5, 23, 30))).toBe('2026-01-05');
	});
});

describe('isIsoDate', () => {
	it('takes real days with four-digit years', () => {
		expect(isIsoDate('2026-11-08')).toBe(true);
		expect(isIsoDate('2028-02-29')).toBe(true);
		expect(isIsoDate('2026-02-29')).toBe(false);
		expect(isIsoDate('2026-13-01')).toBe(false);
		expect(isIsoDate('26-11-08')).toBe(false);
		expect(isIsoDate('')).toBe(false);
		expect(isIsoDate('0050-06-01')).toBe(true);
		expect(isIsoDate('0000-06-01')).toBe(false);
	});
});

describe('dayLabel', () => {
	it('names the day, with the year only for other years', () => {
		expect(dayLabel('2026-11-08', 'de', 2026)).toBe('Sonntag, 8. November');
		expect(dayLabel('2025-11-08', 'en', 2026)).toBe('Saturday, November 8, 2025');
	});
});

describe('shortDate', () => {
	it('is short and in the locale', () => {
		expect(shortDate('2026-11-08', 'de')).toBe('08.11.2026');
		expect(shortDate('2026-11-08', 'en')).toBe('Nov 8, 2026');
		expect(shortDate('0050-06-01', 'en')).toBe('Jun 1, 50');
	});
});

describe('withPeriodEnd', () => {
	const period = { from: '2026-10-01', to: '2026-10-31', other: 'kept' };

	it('sets one end and keeps the rest', () => {
		expect(withPeriodEnd(period, 'to', '2026-11-30')).toEqual({ ...period, to: '2026-11-30' });
	});

	it('drops the other end when the period would end before it starts', () => {
		expect(withPeriodEnd(period, 'from', '2026-12-01')).toEqual({
			...period,
			from: '2026-12-01',
			to: ''
		});
		expect(withPeriodEnd(period, 'to', '2026-09-30')).toEqual({
			...period,
			from: '',
			to: '2026-09-30'
		});
	});
});
