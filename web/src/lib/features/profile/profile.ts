// The signed-in user's own profile (ADR 0004).

import { api, unwrap } from '#lib/api/client.js';
import { isValidGroupName } from '#lib/features/groups/groups.js';
import type { CurrentUser } from '#lib/features/session/current-user.js';

/** The user's name follows the rules of group names: 1 to 100 characters. */
export const isValidDisplayName = isValidGroupName;

/** Changes the name or default currency; fields left out stay as they are. */
export async function updateProfile(change: {
	displayName?: string;
	defaultCurrency?: string;
}): Promise<CurrentUser> {
	return unwrap(
		await api().PATCH('/api/v1/me', {
			body: { ...change, displayName: change.displayName?.trim() }
		})
	);
}
