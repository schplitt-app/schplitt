import { redirect } from '@sveltejs/kit';

import { resolve } from '$app/paths';
import { startGroup, WIDE_QUERY } from '#lib/features/groups/last-group.js';

import type { PageLoad } from './$types';

// On wide screens the groups are on the left already: open one at once
// instead of showing the list twice. Phones keep the list.
export const load: PageLoad = async ({ parent }) => {
	const { groups } = await parent();
	if (!window.matchMedia(WIDE_QUERY).matches) return;
	const groupId = startGroup(groups);
	if (groupId) redirect(307, resolve('/(signed-in)/groups/[groupId]', { groupId }));
};
