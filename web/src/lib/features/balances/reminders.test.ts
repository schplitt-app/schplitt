import { describe, expect, it } from 'vitest';

import type { Member } from '#lib/features/groups/groups.js';

import { agoOf, canRemind, debtorsToRemind, remindedAt } from './reminders';

function member(id: string, extra: Partial<Member> = {}): Member {
	return {
		id,
		displayName: id,
		role: 'member',
		placeholder: false,
		removed: false,
		version: 1,
		...extra
	};
}

const group = {
	me: 'me',
	members: [
		member('me'),
		member('b'),
		member('p', { placeholder: true }),
		member('gone', { removed: true })
	]
};

const pays = (fromMemberId: string, toMemberId: string) => ({
	fromMemberId,
	toMemberId,
	amount: 100
});

describe('canRemind', () => {
	it('lets the user remind members with an account who pay them', () => {
		expect(canRemind(group, pays('b', 'me'))).toBe(true);
	});

	it('leaves out other transfers, placeholders and members who left', () => {
		expect(canRemind(group, pays('me', 'b'))).toBe(false);
		expect(canRemind(group, pays('b', 'p'))).toBe(false);
		expect(canRemind(group, pays('p', 'me'))).toBe(false);
		expect(canRemind(group, pays('gone', 'me'))).toBe(false);
	});
});

describe('debtorsToRemind', () => {
	it('names every payer with an account once, never the user', () => {
		const transfers = [pays('b', 'me'), pays('b', 'p'), pays('me', 'p'), pays('p', 'b')];
		expect(debtorsToRemind(group, transfers)).toEqual(['b']);
	});
});

describe('remindedAt', () => {
	const now = new Date('2026-11-22T12:00:00Z');

	it('takes the latest reminder within the last 24 hours', () => {
		const reminders = [
			{ memberId: 'b', sentAt: '2026-11-22T08:00:00Z' },
			{ memberId: 'b', sentAt: '2026-11-22T10:00:00Z' },
			{ memberId: 'p', sentAt: '2026-11-22T11:00:00Z' }
		];
		expect(remindedAt(reminders, 'b', now)).toEqual(new Date('2026-11-22T10:00:00Z'));
	});

	it('forgets reminders after a day', () => {
		const reminders = [{ memberId: 'b', sentAt: '2026-11-21T12:00:00Z' }];
		expect(remindedAt(reminders, 'b', now)).toBeNull();
	});
});

describe('agoOf', () => {
	const now = new Date('2026-11-22T12:00:00Z');

	it('counts minutes under an hour, at least one, then hours', () => {
		expect(agoOf(new Date('2026-11-22T12:00:00Z'), now)).toEqual({ value: -1, unit: 'minute' });
		expect(agoOf(new Date('2026-11-22T11:15:00Z'), now)).toEqual({ value: -45, unit: 'minute' });
		expect(agoOf(new Date('2026-11-22T08:59:00Z'), now)).toEqual({ value: -3, unit: 'hour' });
	});
});
