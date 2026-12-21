import { readFileSync } from 'node:fs';

import { describe, expect, it } from 'vitest';

import { BUILT_IN_IDS } from './built-in-ids.js';
import { BUILT_IN_ICONS, CATEGORY_ICONS, iconKey } from './category-icons.js';

describe('category icons', () => {
	it('are those of api/category-icons.json, in its order', () => {
		const shared = JSON.parse(readFileSync('../api/category-icons.json', 'utf8')) as {
			icons: string[];
		};
		expect(Object.keys(CATEGORY_ICONS)).toEqual(shared.icons);
		expect(Object.keys(BUILT_IN_ICONS)).toEqual(Object.keys(BUILT_IN_IDS));
	});

	it('show unknown keys as a tag', () => {
		expect(iconKey('ski')).toBe('ski');
		expect(iconKey('rocket')).toBe('tag');
		expect(iconKey(null)).toBe('tag');
	});
});
