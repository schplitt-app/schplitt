import { describe, expect, it } from 'vitest';

import { confirmsDeletion } from './account-deletion.js';

describe('confirmsDeletion', () => {
	it('takes the word in any case, with spaces around it', () => {
		expect(confirmsDeletion(' löschen ', 'LÖSCHEN')).toBe(true);
		expect(confirmsDeletion('LÖSCHEN', 'LÖSCHEN')).toBe(true);
	});

	it('refuses anything else', () => {
		expect(confirmsDeletion('', 'LÖSCHEN')).toBe(false);
		expect(confirmsDeletion('lösch', 'LÖSCHEN')).toBe(false);
	});
});
