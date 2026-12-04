import { errorMessage } from '#lib/api/error-message.js';
import { fetchCurrentUser } from '#lib/features/session/current-user.js';

import type { LayoutLoad } from './$types';

// Single-page app: rendered in the browser only, see vite.config.ts
export const ssr = false;
export const prerender = false;

export const load: LayoutLoad = async ({ fetch, depends }) => {
	// invalidate('app:session') asks again, e.g. after the session ended.
	depends('app:session');
	try {
		return { user: await fetchCurrentUser(fetch), sessionError: null };
	} catch (cause) {
		// Shown instead of the app: without knowing the user, no page works.
		return { user: null, sessionError: errorMessage(cause) };
	}
};
