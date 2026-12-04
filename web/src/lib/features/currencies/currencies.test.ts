import { describe, expect, it } from 'vitest';

import { currencyLabel, currencyName } from './currencies';

describe('currencyLabel', () => {
	it('names the currency in the locale after its code', () => {
		expect(currencyLabel('EUR', 'de')).toBe('EUR – Euro');
		expect(currencyLabel('CHF', 'en')).toBe('CHF – Swiss Franc');
	});

	it('falls back to the code', () => {
		expect(currencyName('XYZ', 'de')).toBe('XYZ');
		expect(currencyLabel('nope', 'de')).toBe('nope');
	});
});
