import { failLoad } from '#lib/api/error-message.js';
import { listReminders } from '#lib/features/balances/reminders.js';
import { filterFromParams, listEntries } from '#lib/features/entries/entries.js';

import type { PageLoad } from './$types';

// Runs again when the filters in the URL change, or for
// invalidate('app:entries') after an entry was saved and
// invalidate('app:reminders') after a reminder was sent.
export const load: PageLoad = async ({ fetch, params, parent, url, depends }) => {
	depends('app:entries', 'app:reminders');
	const filter = filterFromParams(url.searchParams);
	// Asked at once, alongside the group's layout, instead of after it.
	const entries = listEntries(params.groupId, filter, null, fetch);
	// Without a session the answer is 401 and stays unused.
	entries.catch(() => {});
	// The reminders the user sent in the last 24 hours (ADR 0008), so the
	// balances show whom they may remind again. Without them the balances
	// still show; the server refuses a reminder that comes too soon.
	const reminders = listReminders(params.groupId, fetch).catch(() => []);
	const { user } = await parent();
	if (!user) {
		return { filter, entries: null, reminders: [] };
	}
	try {
		return { filter, entries: await entries, reminders: await reminders };
	} catch (cause) {
		failLoad(cause);
	}
};
