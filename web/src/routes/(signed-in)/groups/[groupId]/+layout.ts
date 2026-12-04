import { failLoad } from '#lib/api/error-message.js';
import { getBalances } from '#lib/features/balances/balances.js';
import { listCategories } from '#lib/features/categories/categories.js';
import { listCurrencies } from '#lib/features/currencies/currencies.js';
import { accessOf } from '#lib/features/groups/access.js';
import { getGroup } from '#lib/features/groups/groups.js';
import { listInvites } from '#lib/features/invites/invites.js';

import type { LayoutLoad } from './$types';

// Runs again only for another group, invalidate('app:group') or
// invalidate('app:balances') after an entry was saved, or
// invalidate('app:invites') after an invite was created or revoked; not
// when the page's filters change.
export const load: LayoutLoad = async ({ fetch, params, parent, depends }) => {
	depends('app:group', 'app:balances', 'app:invites');
	const { user } = await parent();
	if (!user) {
		return { group: null, categories: [], currencies: [], balances: null, invites: [] };
	}
	try {
		const [group, categories, currencies, balances] = await Promise.all([
			getGroup(params.groupId, fetch),
			listCategories(params.groupId, fetch),
			listCurrencies(),
			getBalances(params.groupId, fetch)
		]);
		// The members, shown with every page of the group on wide screens,
		// list the open invites to those who may invite; the server refuses
		// others.
		const invites = accessOf(group).canInvite ? await listInvites(params.groupId, fetch) : [];
		return { group, categories, currencies, balances, invites };
	} catch (cause) {
		failLoad(cause);
	}
};
