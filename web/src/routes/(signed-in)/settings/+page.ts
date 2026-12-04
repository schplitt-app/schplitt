import { failLoad } from '#lib/api/error-message.js';
import { listCurrencies } from '#lib/features/currencies/currencies.js';

import type { PageLoad } from './$types';

export const load: PageLoad = async ({ parent }) => {
	const { user } = await parent();
	if (!user) {
		return { currencies: [] };
	}
	try {
		return { currencies: await listCurrencies() };
	} catch (cause) {
		failLoad(cause);
	}
};
