import { describe, expect, it } from 'vitest';

import {
	MAX_AMOUNT,
	amountInput,
	convert,
	formatMoney,
	largestRemainder,
	parseAmount,
	parseRate,
	rateInput
} from './money';

describe('formatMoney', () => {
	it('shows minor units with the currency in the locale', () => {
		expect(formatMoney(4250, 'EUR', 2, 'de')).toBe('42,50 €');
		expect(formatMoney(4250, 'EUR', 2, 'en')).toBe('€42.50');
		expect(formatMoney(1500, 'JPY', 0, 'en')).toBe('¥1,500');
		expect(formatMoney(5, 'EUR', 2, 'en')).toBe('€0.05');
		expect(formatMoney(-125, 'EUR', 2, 'en')).toBe('-€1.25');
	});

	it('stays exact for the largest amounts', () => {
		expect(formatMoney(MAX_AMOUNT - 1, 'EUR', 2, 'en')).toBe('€9,999,999,999.99');
	});
});

describe('amountInput', () => {
	it('writes the amount for editing in the locale', () => {
		expect(amountInput(4250, 2, 'de')).toBe('42,50');
		expect(amountInput(7, 2, 'en')).toBe('0.07');
		expect(amountInput(1500, 0, 'de')).toBe('1500');
	});
});

describe('parseAmount', () => {
	it('reads decimals with a comma or a point', () => {
		expect(parseAmount('42,5', 2, 'de')).toBe(4250);
		expect(parseAmount('42.50', 2, 'de')).toBe(4250);
		expect(parseAmount(' 42 ', 2, 'en')).toBe(4200);
		expect(parseAmount(',5', 2, 'de')).toBe(50);
		expect(parseAmount('1500', 0, 'de')).toBe(1500);
	});

	it('takes grouped digits', () => {
		expect(parseAmount('1.234,56', 2, 'de')).toBe(123456);
		expect(parseAmount('1,234.56', 2, 'en')).toBe(123456);
		expect(parseAmount('1.000', 2, 'de')).toBe(100000);
		expect(parseAmount('1,000', 2, 'en')).toBe(100000);
		expect(parseAmount('1.000.000', 2, 'en')).toBe(100000000);
		expect(parseAmount('1 000,50', 2, 'de')).toBe(100050);
	});

	it('refuses grouping that is no groups of three', () => {
		for (const input of ['1.000.00', '1.5.0', '1,23.45', '12345.678,9']) {
			expect(parseAmount(input, 2, 'en'), input).toBeNull();
		}
		expect(parseAmount('1.23,45', 2, 'de')).toBeNull();
		expect(parseAmount('12.345.678,9', 2, 'de')).toBe(1234567890);
	});

	it('reads a lone mark before three digits as decimals where it is not grouping', () => {
		// "1.000" in English is one; trailing zeros beyond the decimals are fine.
		expect(parseAmount('1.000', 2, 'en')).toBe(100);
		expect(parseAmount('1,500', 3, 'de')).toBe(1500);
	});

	it('refuses what is not an amount the server takes', () => {
		for (const input of ['', ' ', 'abc', '-5', '1e3', '0', '0,00', '1.2.3,4,5', '.']) {
			expect(parseAmount(input, 2, 'en'), input).toBeNull();
		}
		expect(parseAmount('1,5', 0, 'de')).toBeNull();
		expect(parseAmount('10000000000', 2, 'de')).toBe(MAX_AMOUNT);
		expect(parseAmount('10000000000,01', 2, 'de')).toBeNull();
	});
});

describe('parseRate', () => {
	it('normalises rates as the server writes them', () => {
		expect(parseRate('0.9234')).toBe('0.9234');
		expect(parseRate(' 0,9234 ')).toBe('0.9234');
		expect(parseRate('1.50')).toBe('1.5');
		expect(parseRate('007')).toBe('7');
		expect(parseRate('.5')).toBeNull();
		expect(parseRate('0.0000000001')).toBe('0.0000000001');
	});

	it('refuses rates out of range', () => {
		for (const input of ['', '0', '0.000', '-1', '1e2', '1.2.3', '0.00000000001', '12345678901']) {
			expect(parseRate(input), input).toBeNull();
		}
	});

	it('writes rates for the locale', () => {
		expect(rateInput('0.9234', 'de')).toBe('0,9234');
		expect(rateInput('0.9234', 'en')).toBe('0.9234');
	});
});

describe('convert', () => {
	it('rounds half away from zero', () => {
		// 100 USD at 0.9234 is 92.34 EUR.
		expect(convert(10000, '0.9234', 2, 2)).toBe(9234);
		// 0.05 at 0.5 is 0.025, which rounds up.
		expect(convert(5, '0.5', 2, 2)).toBe(3);
		expect(convert(5, '0.49', 2, 2)).toBe(2);
	});

	it('handles currencies with other decimals', () => {
		// 1500 JPY at 0.0061 EUR each is 9.15 EUR.
		expect(convert(1500, '0.0061', 0, 2)).toBe(915);
		// 10 EUR at 163.25 JPY each.
		expect(convert(1000, '163.25', 2, 0)).toBe(1633);
	});
});

describe('largestRemainder', () => {
	const a = '00000000-0000-7000-8000-00000000000a';
	const b = '00000000-0000-7000-8000-00000000000b';
	const c = '00000000-0000-7000-8000-00000000000c';

	it('hands leftover units to the lower member IDs on a tie', () => {
		expect(
			largestRemainder(100, [
				{ member: c, weight: 1 },
				{ member: a, weight: 1 },
				{ member: b, weight: 1 }
			])
		).toEqual([33, 34, 33]);
	});

	it('hands leftover units to the largest remainders first', () => {
		// 1000 · 1/6 = 166.67, 1000 · 2/6 = 333.33, 1000 · 3/6 = 500.
		expect(
			largestRemainder(1000, [
				{ member: a, weight: 1 },
				{ member: b, weight: 2 },
				{ member: c, weight: 3 }
			])
		).toEqual([167, 333, 500]);
	});

	it('stays exact beyond the safe integers of products', () => {
		const shares = largestRemainder(MAX_AMOUNT, [
			{ member: a, weight: 3333 },
			{ member: b, weight: 3333 },
			{ member: c, weight: 3334 }
		]);
		expect(shares).toEqual([333_300_000_000, 333_300_000_000, 333_400_000_000]);
		expect(shares.reduce((x, y) => x + y)).toBe(MAX_AMOUNT);
	});

	it('gives nothing when all weights are zero', () => {
		expect(largestRemainder(0, [{ member: a, weight: 0 }])).toEqual([0]);
	});
});
