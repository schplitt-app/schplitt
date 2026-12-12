import { failLoad } from '#lib/api/error-message.js';
import { getAgentSettings } from '#lib/features/ai-apps/ai-access.js';
import { fetchAgentEndpoint } from '#lib/features/ai-apps/ai-apps.js';
import { listCurrencies } from '#lib/features/currencies/currencies.js';

import type { PageLoad } from './$types';

export const load: PageLoad = async ({ fetch, parent }) => {
	const { user } = await parent();
	if (!user) {
		return { currencies: [], agentEndpoint: null, agentSettings: null };
	}
	try {
		const [currencies, agentEndpoint] = await Promise.all([
			listCurrencies(),
			fetchAgentEndpoint(fetch)
		]);
		// Without the endpoint there is nothing AI apps could use.
		const agentSettings = agentEndpoint ? await getAgentSettings() : null;
		return { currencies, agentEndpoint, agentSettings };
	} catch (cause) {
		failLoad(cause);
	}
};
