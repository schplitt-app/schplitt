// A user's groups and their members (ADR 0004).

import { api, unwrap } from '#lib/api/client.js';
import type { components } from '#lib/api/schema.js';
import { m } from '#lib/paraglide/messages.js';

export type GroupSummary = components['schemas']['GroupSummaryResponse'];
export type Group = components['schemas']['GroupResponse'];
export type Member = components['schemas']['MemberResponse'];

/** Group names have 1 to 100 characters once trimmed and NFC-normalised, as the server checks. */
export const GROUP_NAME_MAX = 100;

/** The signed-in user's groups, ordered by name. */
export async function listGroups(fetcher: typeof fetch = fetch): Promise<GroupSummary[]> {
	return unwrap(await api(fetcher).GET('/api/v1/groups'));
}

/** A group with its members; 404 if it does not exist or the user is not a member. */
export async function getGroup(groupId: string, fetcher: typeof fetch = fetch): Promise<Group> {
	return unwrap(
		await api(fetcher).GET('/api/v1/groups/{groupId}', { params: { path: { groupId } } })
	);
}

/** Creates a group with the signed-in user as its owner. */
export async function createGroup(name: string, baseCurrency: string): Promise<Group> {
	return unwrap(await api().POST('/api/v1/groups', { body: { name: name.trim(), baseCurrency } }));
}

export function isValidGroupName(name: string): boolean {
	const length = [...name.trim().normalize('NFC')].length;
	return length >= 1 && length <= GROUP_NAME_MAX;
}

/**
 * The members to list: current members only, the user first, the others by
 * name. Removed members appear with the balances they still have.
 */
export function currentMembers(group: Pick<Group, 'members' | 'me'>, locale: string): Member[] {
	const collator = new Intl.Collator(locale, { sensitivity: 'base' });
	return group.members
		.filter((member) => !member.removed)
		.toSorted((a, b) => {
			if (a.id === group.me) return -1;
			if (b.id === group.me) return 1;
			return collator.compare(a.displayName, b.displayName);
		});
}

/** A member's name, marked if they left; "?" for IDs the group does not list. */
export function memberName(group: Pick<Group, 'members'>, id: string): string {
	const member = group.members.find((candidate) => candidate.id === id);
	if (!member) return '?';
	return member.removed ? m.entry_removed_member({ name: member.displayName }) : member.displayName;
}

/** The name to choose a member by, "Alice (Du)" for the user. */
export function memberLabel(group: Pick<Group, 'members' | 'me'>, id: string): string {
	const name = memberName(group, id);
	return id === group.me ? `${name} (${m.member_you()})` : name;
}

export type Permissions = components['schemas']['Permissions'];
export type MemberRole = components['schemas']['MemberRole'];

/** Placeholder names follow the rules of group names: 1 to 100 characters. */
export const isValidMemberName = isValidGroupName;

/** Changes the group's name, base currency or permissions, based on `version`; owners only. */
export async function updateGroup(
	group: Pick<Group, 'id' | 'version'>,
	change: {
		name?: string;
		baseCurrency?: string;
		permissions?: Permissions;
		/** How far AI agents may go in the group (ADR 0012). */
		aiAccess?: components['schemas']['AgentAccessDto'];
	}
): Promise<Group> {
	return unwrap(
		await api().PATCH('/api/v1/groups/{groupId}', {
			params: { path: { groupId: group.id } },
			body: { ...change, name: change.name?.trim(), version: group.version }
		})
	);
}

/** Deletes the group for all its members; owners only. */
export async function deleteGroup(group: Pick<Group, 'id' | 'version'>): Promise<void> {
	unwrap(
		await api().DELETE('/api/v1/groups/{groupId}', {
			params: { path: { groupId: group.id }, query: { version: group.version } }
		})
	);
}

/** Adds a placeholder for someone without an account. */
export async function addPlaceholder(groupId: string, displayName: string): Promise<Member> {
	return unwrap(
		await api().POST('/api/v1/groups/{groupId}/members', {
			params: { path: { groupId } },
			body: { displayName: displayName.trim() }
		})
	);
}

/** Renames a placeholder or changes a member's role, based on the member's `version`. */
export async function updateMember(
	groupId: string,
	member: Pick<Member, 'id' | 'version'>,
	change: { displayName?: string; role?: MemberRole }
): Promise<Member> {
	return unwrap(
		await api().PATCH('/api/v1/groups/{groupId}/members/{memberId}', {
			params: { path: { groupId, memberId: member.id } },
			body: { ...change, displayName: change.displayName?.trim(), version: member.version }
		})
	);
}

/** Removes a member; the user's own member leaves the group. Their entries stay. */
export async function removeMember(
	groupId: string,
	member: Pick<Member, 'id' | 'version'>
): Promise<void> {
	unwrap(
		await api().DELETE('/api/v1/groups/{groupId}/members/{memberId}', {
			params: { path: { groupId, memberId: member.id }, query: { version: member.version } }
		})
	);
}
