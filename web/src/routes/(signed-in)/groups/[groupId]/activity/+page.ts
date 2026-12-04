import { failLoad } from '#lib/api/error-message.js';
import { listActivities } from '#lib/features/activity/activity.js';

import type { PageLoad } from './$types';

// The newest page of the group's activity log (ADR 0006).
export const load: PageLoad = async ({ fetch, params, parent }) => {
	// Asked at once, alongside the group's layout.
	const activities = listActivities(params.groupId, null, fetch);
	// Without a session the answer is 401 and stays unused.
	activities.catch(() => {});
	const { user } = await parent();
	if (!user) {
		return { activities: null };
	}
	try {
		return { activities: await activities };
	} catch (cause) {
		failLoad(cause);
	}
};
