import { describe, expect, it } from 'vitest';

import {
	NO_FILTER,
	SEARCH_MAX,
	appendPage,
	byDate,
	canChange,
	filterFromParams,
	filterToParams,
	isFiltered,
	partOf,
	limitSearch,
	type Entry
} from './entries';

const me = 'me';
const other = 'other';

function group(role: 'owner' | 'member', membersCanEditAllEntries: boolean) {
	return {
		me,
		members: [{ id: me, displayName: 'Me', role, placeholder: false, removed: false, version: 1 }],
		permissions: { membersCanInvite: true, membersCanManageMembers: true, membersCanEditAllEntries }
	};
}

function expense(fields: Partial<Extract<Entry, { type: 'expense' }>> = {}): Entry {
	return {
		type: 'expense',
		id: 'e',
		title: 'Dinner',
		spentOn: '2026-11-01',
		amount: 100,
		currency: 'EUR',
		baseAmount: 100,
		payers: [{ memberId: other, amount: 100, baseAmount: 100 }],
		splitMethod: 'equal',
		shares: [],
		createdBy: other,
		version: 1,
		receiptCount: 0,
		...fields
	};
}

function payment(fields: Partial<Extract<Entry, { type: 'payment' }>> = {}): Entry {
	return {
		type: 'payment',
		id: 'p',
		fromMemberId: other,
		toMemberId: 'third',
		amount: 100,
		currency: 'EUR',
		baseAmount: 100,
		paidOn: '2026-11-01',
		createdBy: other,
		version: 1,
		...fields
	};
}

describe('filters', () => {
	it('round-trip through the URL, leaving out what is not set', () => {
		const params = new URLSearchParams('q=%20pizza%20&category=none&from=2026-11-01&colour=red');
		const filter = filterFromParams(params);
		expect(filter).toEqual({ ...NO_FILTER, q: ' pizza ', category: 'none', from: '2026-11-01' });
		expect(filterToParams(filter).toString()).toBe('q=pizza&category=none&from=2026-11-01');
		expect(isFiltered(filter)).toBe(true);
		expect(isFiltered({ ...NO_FILTER, q: '  ' })).toBe(false);
	});
});

describe('canChange', () => {
	it('lets owners and everyone in trusting groups change all entries', () => {
		expect(canChange(expense(), group('owner', false))).toBe(true);
		expect(canChange(payment(), group('member', true))).toBe(true);
	});

	it('lets members of strict groups change only their own entries', () => {
		const strict = group('member', false);
		expect(canChange(expense(), strict)).toBe(false);
		expect(canChange(expense({ createdBy: me }), strict)).toBe(true);
		const paidByMe = [{ memberId: me, amount: 100, baseAmount: 100 }];
		expect(canChange(expense({ payers: paidByMe }), strict)).toBe(true);
		const paidTogether = [
			{ memberId: me, amount: 40, baseAmount: 40 },
			{ memberId: other, amount: 60, baseAmount: 60 }
		];
		expect(canChange(expense({ payers: paidTogether }), strict)).toBe(true);
		expect(canChange(payment(), strict)).toBe(false);
		expect(canChange(payment({ fromMemberId: me }), strict)).toBe(true);
		expect(canChange(payment({ toMemberId: me }), strict)).toBe(true);
	});
});

describe('partOf', () => {
	it('gives what a member paid and their share in the base currency', () => {
		const dinner = expense({
			payers: [
				{ memberId: me, amount: 40, baseAmount: 36 },
				{ memberId: other, amount: 60, baseAmount: 54 }
			],
			shares: [{ memberId: other, value: null, amount: 100, baseAmount: 90 }]
		});
		if (dinner.type !== 'expense') throw new Error('an expense');
		expect(partOf(dinner, me)).toEqual({ paid: 36, share: 0 });
		expect(partOf(dinner, other)).toEqual({ paid: 54, share: 90 });
		expect(partOf(dinner, 'third')).toEqual({ paid: 0, share: 0 });
	});
});

describe('byDate', () => {
	it('groups neighbours of the same day', () => {
		const days = byDate([
			payment({ id: '1', paidOn: '2026-11-02' }),
			expense({ id: '2', spentOn: '2026-11-02' }),
			expense({ id: '3', spentOn: '2026-11-01' })
		]);
		expect(days.map(({ date, entries }) => [date, entries.map(({ id }) => id)])).toEqual([
			['2026-11-02', ['1', '2']],
			['2026-11-01', ['3']]
		]);
	});
});

describe('limitSearch', () => {
	it('cuts long texts without splitting characters', () => {
		const text = 'a'.repeat(SEARCH_MAX - 1) + '🍕🍕';
		expect(limitSearch(text)).toBe('a'.repeat(SEARCH_MAX - 1) + '🍕');
		expect(limitSearch(undefined)).toBeUndefined();
	});
});

describe('appendPage', () => {
	it('leaves out entries that are shown already', () => {
		const shown = [expense({ id: '1' }), payment({ id: '2' })];
		const page = [expense({ id: '1', spentOn: '2026-10-01' }), expense({ id: '3' })];
		expect(appendPage(shown, page).map(({ id }) => id)).toEqual(['1', '2', '3']);
	});
});
