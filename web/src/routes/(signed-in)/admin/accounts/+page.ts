import { failLoad } from '#lib/api/error-message.js';
import { listPendingAccounts } from '#lib/features/accounts/pending-accounts.js';

import type { PageLoad } from './$types';

// Runs again for invalidate('app:pending-accounts') after an account was
// approved or declined.
export const load: PageLoad = async ({ fetch, parent, depends }) => {
	depends('app:pending-accounts');
	const { user } = await parent();
	if (!user) {
		return { accounts: [] };
	}
	try {
		return { accounts: await listPendingAccounts(fetch) };
	} catch (cause) {
		failLoad(cause);
	}
};
