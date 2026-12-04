import { redirect } from '@sveltejs/kit';

import { failLoad } from '#lib/api/error-message.js';
import { getStatistics, statisticsFilterFromParams } from '#lib/features/statistics/statistics.js';

import type { PageLoad } from './$types';

// Runs again when the filters in the URL change.
export const load: PageLoad = async ({ fetch, params, parent, url }) => {
	const filter = statisticsFilterFromParams(url.searchParams);
	// Asked at once, alongside the group's layout.
	const statistics = getStatistics(params.groupId, filter, fetch);
	// Without a session the answer is 401 and stays unused.
	statistics.catch(() => {});
	const { user, group } = await parent();
	if (!user || !group) {
		return { filter, statistics: null };
	}
	// A member the group does not know, e.g. from an old link: the whole group.
	if (filter.member && !group.members.some((member) => member.id === filter.member)) {
		const without = new URL(url);
		without.searchParams.delete('member');
		redirect(307, `${without.pathname}${without.search}`);
	}
	try {
		return { filter, statistics: await statistics };
	} catch (cause) {
		failLoad(cause);
	}
};
