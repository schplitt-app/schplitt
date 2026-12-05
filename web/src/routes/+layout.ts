import { errorMessage } from '#lib/api/error-message.js';
import { fetchLegalLinks } from '#lib/features/legal/legal-links.js';
import { fetchCurrentUser } from '#lib/features/session/current-user.js';

import type { LayoutLoad } from './$types';

// Single-page app: rendered in the browser only, see vite.config.ts
export const ssr = false;
export const prerender = false;

export const load: LayoutLoad = async ({ fetch, depends }) => {
	// invalidate('app:session') asks again, e.g. after the session ended.
	depends('app:session');
	// Not awaited, so a slow answer never holds the app up; it never fails.
	const legalLinks = fetchLegalLinks(fetch);
	try {
		return { user: await fetchCurrentUser(fetch), sessionError: null, legalLinks };
	} catch (cause) {
		// Shown instead of the app: without knowing the user, no page works.
		return { user: null, sessionError: errorMessage(cause), legalLinks };
	}
};
