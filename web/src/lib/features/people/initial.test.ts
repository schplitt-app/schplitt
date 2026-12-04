import { describe, expect, it } from 'vitest';

import { initial } from './initial';

describe('initial', () => {
	it('takes the first character the reader sees', () => {
		expect(initial(' alice', 'de')).toBe('A');
		expect(initial('ölaf', 'de')).toBe('Ö');
		expect(initial('🇩🇪 Team', 'de')).toBe('🇩🇪');
		expect(initial('👩‍👩‍👧 Familie', 'de')).toBe('👩‍👩‍👧');
		expect(initial('istanbul', 'tr')).toBe('İ');
	});

	it('has a stand-in for an empty name', () => {
		expect(initial('  ', 'de')).toBe('?');
	});
});
