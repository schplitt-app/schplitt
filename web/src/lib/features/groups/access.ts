// What the signed-in user may do in a group, as the server's `GroupAccess`
// decides it (ADR 0004). The server checks again; this only hides actions
// that it would refuse.

import type { Category } from '#lib/features/categories/categories.js';

import type { Group, Member } from './groups.js';

export interface Access {
	isOwner: boolean;
	/** Rename the group, change its currency or permissions, delete it. */
	canChangeSettings: boolean;
	/** Make members owners or owners members. */
	canChangeRoles: boolean;
	/** Add, rename and remove placeholders, and remove members who are not owners. */
	canManageMembers: boolean;
	/** Create invite links and see the group's invites. */
	canInvite: boolean;
	/** Personal invites hand a placeholder over, so they need both rights. */
	canInviteForPlaceholders: boolean;
	/** Change and delete every entry and every category; nobody renames built-in ones. */
	canEditAllEntries: boolean;
}

export function accessOf(group: Pick<Group, 'members' | 'me' | 'permissions'>): Access {
	const me = group.members.find((member) => member.id === group.me);
	const isOwner = me?.role === 'owner';
	const canManageMembers = isOwner || group.permissions.membersCanManageMembers;
	const canInvite = isOwner || group.permissions.membersCanInvite;
	return {
		isOwner,
		canChangeSettings: isOwner,
		canChangeRoles: isOwner,
		canManageMembers,
		canInvite,
		canInviteForPlaceholders: canInvite && canManageMembers,
		canEditAllEntries: isOwner || group.permissions.membersCanEditAllEntries
	};
}

/** Removing someone else; leaving is always allowed and lives in the settings. */
export function canRemove(access: Access, group: Pick<Group, 'me'>, target: Member): boolean {
	if (target.id === group.me || target.removed) return false;
	return target.role === 'owner' ? access.isOwner : access.canManageMembers;
}

/** Owners revoke every invite, members those they created. */
export function canRevoke(
	access: Access,
	group: Pick<Group, 'me'>,
	invite: { createdBy: string }
): boolean {
	return access.isOwner || invite.createdBy === group.me;
}

/**
 * Renaming and deleting a category of the group's own: those who may edit all
 * entries, and who added it (ADR 0005). Built-in ones nobody renames.
 */
export function canChangeCategory(
	access: Access,
	group: Pick<Group, 'me'>,
	category: Pick<Category, 'key' | 'createdBy'>
): boolean {
	if (category.key != null) return false;
	return access.canEditAllEntries || category.createdBy === group.me;
}

/**
 * Deleting and restoring built-in categories: those who may edit all entries,
 * once the server knows how (ADR 0005).
 */
export function canChangeBuiltInCategories(
	access: Access,
	group: Pick<Group, 'builtInCategoriesDeletable'>
): boolean {
	return access.canEditAllEntries && group.builtInCategoriesDeletable === true;
}
