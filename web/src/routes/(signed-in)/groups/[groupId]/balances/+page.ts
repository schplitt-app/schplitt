import { redirect } from '@sveltejs/kit';

import { resolve } from '$app/paths';
import { listReminders } from '#lib/features/balances/reminders.js';
import { WIDEST_QUERY } from '#lib/features/groups/last-group.js';

import type { PageLoad } from './$types';

// A tab below 1280 px, as in the app; from there the balances are next to
// the entries. The reminders the user sent in the last 24 hours (ADR 0008)
// show whom they may remind again. Without them the page still shows the
// balances; the server refuses a reminder that comes too soon.
export const load: PageLoad = async ({ fetch, params, parent, depends }) => {
	if (window.matchMedia(WIDEST_QUERY).matches) {
		redirect(307, resolve('/(signed-in)/groups/[groupId]', { groupId: params.groupId }));
	}
	depends('app:reminders');
	// Asked at once, alongside the group's layout.
	const reminders = listReminders(params.groupId, fetch).catch(() => []);
	const { user } = await parent();
	return { reminders: user ? await reminders : [] };
};
