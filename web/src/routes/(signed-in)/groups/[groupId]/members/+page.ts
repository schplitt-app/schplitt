import { redirect } from '@sveltejs/kit';

import { resolve } from '$app/paths';
import { WIDE_QUERY } from '#lib/features/groups/last-group.js';

import type { PageLoad } from './$types';

// From 1024 px the members are in the left column, next to the group.
export const load: PageLoad = ({ params }) => {
	if (window.matchMedia(WIDE_QUERY).matches) {
		redirect(307, resolve('/(signed-in)/groups/[groupId]', { groupId: params.groupId }));
	}
};
