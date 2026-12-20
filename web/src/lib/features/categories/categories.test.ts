import { readFileSync } from 'node:fs';

import { describe, expect, it } from 'vitest';

import { BUILT_IN_IDS } from './built-in-ids.js';
import { deletedBuiltIns, type Category } from './categories.js';

describe('built-in categories', () => {
	it('have the IDs the server stores', () => {
		const migration = readFileSync(
			'../server/migrations/20261029221843_initial_schema.sql',
			'utf8'
		);
		const stored = [...migration.matchAll(/\('([0-9a-f-]{36})', '([a-z_]+)'\)/g)];
		expect(Object.fromEntries(stored.map(([, id, key]) => [key, id]))).toEqual(BUILT_IN_IDS);
	});

	it('are deleted if the group no longer lists them', () => {
		const left = Object.entries(BUILT_IN_IDS)
			.filter(([key]) => key !== 'rent' && key !== 'gifts')
			.map(([key, id]): Category => ({ id, key, version: 1 }));
		const own: Category = { id: 'k1', name: 'Skipass', version: 1 };
		expect(deletedBuiltIns([...left, own]).map((category) => category.key)).toEqual([
			'rent',
			'gifts'
		]);
	});
});
