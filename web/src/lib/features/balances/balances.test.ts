import { describe, expect, it } from 'vitest';

import type { Member } from '#lib/features/groups/groups.js';

import { balanceOf, balanceRows, sortTransfers } from './balances';

function member(id: string, displayName: string, removed = false): Member {
	return { id, displayName, role: 'member', placeholder: false, removed, version: 1 };
}

const group = {
	me: 'me',
	members: [
		member('me', 'Mia'),
		member('b', 'Bruno'),
		member('c', 'Carla'),
		member('d', 'Dario', true)
	]
};

describe('balanceOf', () => {
	it('is zero for members the server leaves out', () => {
		const balances = { balances: [{ memberId: 'b', amount: -500 }] };
		expect(balanceOf(balances, 'b')).toBe(-500);
		expect(balanceOf(balances, 'me')).toBe(0);
	});
});

describe('balanceRows', () => {
	it('lists current members with zero too, removed ones only with a balance, most owed first', () => {
		const balances = {
			balances: [
				{ memberId: 'b', amount: -3000 },
				{ memberId: 'd', amount: 1000 },
				{ memberId: 'me', amount: 2000 }
			]
		};
		expect(balanceRows(group, balances, 'de')).toEqual([
			{ memberId: 'me', amount: 2000 },
			{ memberId: 'd', amount: 1000 },
			{ memberId: 'c', amount: 0 },
			{ memberId: 'b', amount: -3000 }
		]);
		expect(balanceRows(group, { balances: [] }, 'de').map((row) => row.memberId)).toEqual([
			'me',
			'b',
			'c'
		]);
	});
});

describe('sortTransfers', () => {
	it('puts the transfers the user is part of first, keeping the order otherwise', () => {
		const transfers = [
			{ fromMemberId: 'b', toMemberId: 'c', amount: 1 },
			{ fromMemberId: 'b', toMemberId: 'me', amount: 2 },
			{ fromMemberId: 'd', toMemberId: 'c', amount: 3 },
			{ fromMemberId: 'me', toMemberId: 'c', amount: 4 }
		];
		expect(sortTransfers(transfers, 'me').map((transfer) => transfer.amount)).toEqual([2, 4, 1, 3]);
	});
});
