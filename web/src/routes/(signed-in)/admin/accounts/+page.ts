import { error } from '@sveltejs/kit';

import { failLoad } from '#lib/api/error-message.js';
import { listPendingAccounts } from '#lib/features/accounts/pending-accounts.js';
import { m } from '#lib/paraglide/messages.js';

import type { PageLoad } from './$types';

// Runs again for invalidate('app:pending-accounts') after an account was
// approved or declined.
export const load: PageLoad = async ({ fetch, parent, depends }) => {
	depends('app:pending-accounts');
	const { user } = await parent();
	if (!user?.approved) {
		return { accounts: [] };
	}
	// Only admins review accounts; others need not ask the server.
	if (!user.admin) {
		error(403, m.error_forbidden());
	}
	try {
		return { accounts: await listPendingAccounts(fetch) };
	} catch (cause) {
		failLoad(cause);
	}
};
