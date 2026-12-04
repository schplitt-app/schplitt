import { describe, expect, it } from 'vitest';

import { currentMembers, isValidGroupName, type Member } from './groups';

function member(id: string, displayName: string, removed = false): Member {
	return { id, displayName, role: 'member', placeholder: false, removed, version: 1 };
}

describe('isValidGroupName', () => {
	it('needs 1 to 100 characters once trimmed, counted as the server does', () => {
		expect(isValidGroupName('Rom')).toBe(true);
		expect(isValidGroupName('   ')).toBe(false);
		expect(isValidGroupName('a'.repeat(100))).toBe(true);
		expect(isValidGroupName('a'.repeat(101))).toBe(false);
		// One character each, though two UTF-16 units.
		expect(isValidGroupName('🍕'.repeat(100))).toBe(true);
		// "é" as e + combining accent is one character after normalising.
		expect(isValidGroupName('e\u0301'.repeat(100))).toBe(true);
	});
});

describe('currentMembers', () => {
	it('lists the user first, the others by name, without removed members', () => {
		const group = {
			me: 'me',
			members: [
				member('z', 'zoe'),
				member('gone', 'Anton', true),
				member('me', 'Mia'),
				member('a', 'Ärne'),
				member('b', 'Bruno')
			]
		};
		expect(currentMembers(group, 'de').map((m) => m.displayName)).toEqual([
			'Mia',
			'Ärne',
			'Bruno',
			'zoe'
		]);
	});
});
