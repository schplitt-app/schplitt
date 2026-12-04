import { failLoad } from '#lib/api/error-message.js';
import { listAllEntries } from '#lib/features/export/export.js';

import type { PageLoad } from './$types';

// Every entry of the group, for the printable report (ADR 0006).
export const load: PageLoad = async ({ fetch, params, parent }) => {
	// Asked at once, alongside the group's layout.
	const entries = listAllEntries(params.groupId, fetch);
	// Without a session the answer is 401 and stays unused.
	entries.catch(() => {});
	const { user } = await parent();
	if (!user) {
		return { entries: null };
	}
	try {
		return { entries: await entries };
	} catch (cause) {
		failLoad(cause);
	}
};
