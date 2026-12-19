// Passkeys belong to the identity provider (ADR 0002): the server sends the
// browser there to add one and back to the settings with `?passkey=<result>`.

import { api, unwrap } from '#lib/api/client.js';
import type { components } from '#lib/api/schema.js';

type AuthConfig = components['schemas']['AuthConfigResponse'];

/** How adding a passkey went, as the server reports it in `?passkey=`. */
export type PasskeyResult = 'added' | 'cancelled' | 'failed' | 'other_account';

const RESULTS: readonly PasskeyResult[] = ['added', 'cancelled', 'failed', 'other_account'];

/** Handled by the server, which redirects to the identity provider. */
export const ADD_PASSKEY_URL = '/api/v1/auth/add-passkey';

export interface PasskeyOptions {
	/** The provider's page to rename and delete passkeys, if it is known. */
	manageUrl: string | null;
}

/** What `config` offers; `null` if this server lets nobody add passkeys. */
export function passkeyOptions(config: AuthConfig): PasskeyOptions | null {
	const parameters = config.addPasskeyParameters;
	if (!parameters) return null;
	// `kc_action` is Keycloak's, whose account page is below the issuer.
	const keycloak = 'kc_action' in parameters;
	return {
		manageUrl: keycloak
			? `${config.issuer.replace(/\/$/, '')}/account/account-security/signing-in`
			: null
	};
}

/** Never keeps the settings from loading: `null` if the server doesn't answer. */
export async function fetchPasskeyOptions(
	fetcher: typeof fetch = fetch
): Promise<PasskeyOptions | null> {
	try {
		return passkeyOptions(unwrap(await api(fetcher).GET('/api/v1/auth-config')));
	} catch {
		return null;
	}
}

export function passkeyResult(query: Pick<URLSearchParams, 'get'>): PasskeyResult | null {
	const value = query.get('passkey');
	return RESULTS.find((result) => result === value) ?? null;
}
