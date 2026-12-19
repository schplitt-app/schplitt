import { failLoad } from '#lib/api/error-message.js';
import { getAgentSettings } from '#lib/features/ai-apps/ai-access.js';
import { fetchAgentEndpoint } from '#lib/features/ai-apps/ai-apps.js';
import { listCurrencies } from '#lib/features/currencies/currencies.js';
import { fetchPasskeyOptions, fetchPasskeys } from '#lib/features/passkeys/passkeys.js';

import type { PageLoad } from './$types';

export const load: PageLoad = async ({ fetch, parent }) => {
	const { user } = await parent();
	if (!user) {
		return {
			currencies: [],
			agentEndpoint: null,
			agentSettings: null,
			passkeys: null,
			passkeyList: null
		};
	}
	try {
		const [currencies, agentEndpoint, passkeys] = await Promise.all([
			listCurrencies(),
			fetchAgentEndpoint(fetch),
			fetchPasskeyOptions(fetch)
		]);
		// Without the endpoint there is nothing AI apps could use.
		const agentSettings = agentEndpoint ? await getAgentSettings() : null;
		// Not awaited: it takes the provider's answer, and no other setting does.
		const passkeyList = passkeys ? fetchPasskeys(fetch) : Promise.resolve(null);
		return { currencies, agentEndpoint, agentSettings, passkeys, passkeyList };
	} catch (cause) {
		failLoad(cause);
	}
};
