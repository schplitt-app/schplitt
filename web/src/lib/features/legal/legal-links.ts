// The operator's privacy policy and legal notice. Each server names its
// own pages (PRIVACY_POLICY_URL, LEGAL_NOTICE_URL); Schplitt only links.

import { api, unwrap } from '#lib/api/client.js';
import type { components } from '#lib/api/schema.js';

export type LegalLinks = components['schemas']['LegalLinksResponse'];

/**
 * The server's pages; none if it names none or doesn't answer. The links
 * are a footnote, so they never keep the app from loading.
 */
export async function fetchLegalLinks(fetcher: typeof fetch = fetch): Promise<LegalLinks> {
	try {
		return unwrap(await api(fetcher).GET('/api/v1/legal-links'));
	} catch {
		return {};
	}
}
