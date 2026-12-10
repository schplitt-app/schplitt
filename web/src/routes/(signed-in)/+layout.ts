import { failLoad } from '#lib/api/error-message.js';
import { listGroups } from '#lib/features/groups/groups.js';

import type { LayoutLoad } from './$types';

// The groups show on the start page and, on wide screens, next to every
// page. Runs again for invalidate('app:groups') after a group was created,
// left or deleted, for invalidate('app:group') after one was renamed, and
// for invalidate('app:balances') after an entry changed the user's balance.
export const load: LayoutLoad = async ({ fetch, parent, depends }) => {
	depends('app:groups', 'app:group', 'app:balances');
	const { user } = await parent();
	// A waiting account sees only that it waits (ADR 0004).
	if (!user?.approved) {
		return { groups: [] };
	}
	try {
		return { groups: await listGroups(fetch) };
	} catch (cause) {
		failLoad(cause);
	}
};
