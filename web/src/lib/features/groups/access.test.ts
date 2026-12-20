import { describe, expect, it } from 'vitest';

import {
	accessOf,
	canChangeBuiltInCategories,
	canChangeCategory,
	canRemove,
	canRevoke
} from './access';
import type { Group, Member } from './groups';

function member(id: string, role: Member['role'], extra: Partial<Member> = {}): Member {
	return { id, displayName: id, role, placeholder: false, removed: false, version: 1, ...extra };
}

const NOTHING_ALLOWED = {
	membersCanInvite: false,
	membersCanManageMembers: false,
	membersCanEditAllEntries: false
};

function group(me: Member['role'], permissions = NOTHING_ALLOWED): Group {
	return {
		id: 'g',
		name: 'G',
		baseCurrency: 'EUR',
		permissions,
		version: 1,
		me: 'me',
		members: [
			member('me', me),
			member('owner', 'owner'),
			member('bob', 'member'),
			member('ghost', 'member', { placeholder: true })
		]
	};
}

describe('accessOf', () => {
	it('lets owners do everything, whatever the switches say', () => {
		expect(accessOf(group('owner'))).toEqual({
			isOwner: true,
			canChangeSettings: true,
			canChangeRoles: true,
			canManageMembers: true,
			canInvite: true,
			canInviteForPlaceholders: true,
			canEditAllEntries: true
		});
	});

	it('lets members do what the switches allow', () => {
		expect(accessOf(group('member'))).toMatchObject({
			isOwner: false,
			canChangeSettings: false,
			canChangeRoles: false,
			canManageMembers: false,
			canInvite: false,
			canInviteForPlaceholders: false,
			canEditAllEntries: false
		});
		const inviteOnly = { ...NOTHING_ALLOWED, membersCanInvite: true };
		expect(accessOf(group('member', inviteOnly))).toMatchObject({
			canInvite: true,
			canInviteForPlaceholders: false
		});
		const both = { ...inviteOnly, membersCanManageMembers: true };
		expect(accessOf(group('member', both))).toMatchObject({
			canManageMembers: true,
			canInviteForPlaceholders: true,
			canEditAllEntries: false
		});
		const editing = { ...NOTHING_ALLOWED, membersCanEditAllEntries: true };
		expect(accessOf(group('member', editing))).toMatchObject({ canEditAllEntries: true });
	});
});

describe('canRemove', () => {
	it('leaves owners to owners and others to those managing members', () => {
		const managing = group('member', { ...NOTHING_ALLOWED, membersCanManageMembers: true });
		const access = accessOf(managing);
		const [me, owner, bob, ghost] = managing.members;
		expect(canRemove(access, managing, owner)).toBe(false);
		expect(canRemove(access, managing, bob)).toBe(true);
		expect(canRemove(access, managing, ghost)).toBe(true);
		// Leaving is its own action.
		expect(canRemove(access, managing, me)).toBe(false);

		const owners = group('owner');
		expect(canRemove(accessOf(owners), owners, owners.members[1])).toBe(true);
	});

	it('does not offer to remove someone who left already', () => {
		const owners = group('owner');
		expect(canRemove(accessOf(owners), owners, member('gone', 'member', { removed: true }))).toBe(
			false
		);
	});
});

describe('canRevoke', () => {
	it('lets owners revoke every invite and members their own', () => {
		const members = group('member', { ...NOTHING_ALLOWED, membersCanInvite: true });
		const access = accessOf(members);
		expect(canRevoke(access, members, { createdBy: 'me' })).toBe(true);
		expect(canRevoke(access, members, { createdBy: 'bob' })).toBe(false);
		const owners = group('owner');
		expect(canRevoke(accessOf(owners), owners, { createdBy: 'bob' })).toBe(true);
	});
});

describe('canChangeCategory', () => {
	const own = (createdBy: string | null) => ({ key: null, createdBy });

	it('lets members change the categories they added', () => {
		const members = group('member');
		const access = accessOf(members);
		expect(canChangeCategory(access, members, own('me'))).toBe(true);
		expect(canChangeCategory(access, members, own('bob'))).toBe(false);
		expect(canChangeCategory(access, members, own(null))).toBe(false);
	});

	it('lets owners and, with the switch, everyone change all of them', () => {
		const owners = group('owner');
		expect(canChangeCategory(accessOf(owners), owners, own('bob'))).toBe(true);
		const editing = group('member', { ...NOTHING_ALLOWED, membersCanEditAllEntries: true });
		expect(canChangeCategory(accessOf(editing), editing, own(null))).toBe(true);
	});

	it('leaves built-in categories alone', () => {
		const owners = group('owner');
		const builtIn = { key: 'groceries', createdBy: null };
		expect(canChangeCategory(accessOf(owners), owners, builtIn)).toBe(false);
	});
});

describe('canChangeBuiltInCategories', () => {
	it('follows the right to edit all entries, if the server knows how', () => {
		const deletable = { builtInCategoriesDeletable: true };
		const editing = group('member', { ...NOTHING_ALLOWED, membersCanEditAllEntries: true });
		expect(canChangeBuiltInCategories(accessOf(group('owner')), deletable)).toBe(true);
		expect(canChangeBuiltInCategories(accessOf(editing), deletable)).toBe(true);
		expect(canChangeBuiltInCategories(accessOf(group('member')), deletable)).toBe(false);
		expect(canChangeBuiltInCategories(accessOf(group('owner')), {})).toBe(false);
	});
});
