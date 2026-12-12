import { failLoad } from '#lib/api/error-message.js';
import { fetchAgentEndpoint } from '#lib/features/ai-apps/ai-apps.js';
import { listCurrencies } from '#lib/features/currencies/currencies.js';

import type { PageLoad } from './$types';

export const load: PageLoad = async ({ fetch, parent }) => {
	const { user } = await parent();
	if (!user) {
		return { currencies: [], agentEndpoint: null };
	}
	try {
		const [currencies, agentEndpoint] = await Promise.all([
			listCurrencies(),
			fetchAgentEndpoint(fetch)
		]);
		return { currencies, agentEndpoint };
	} catch (cause) {
		failLoad(cause);
	}
};
