// Passkeys belong to the identity provider (ADR 0002): the server sends the
// browser there to add or delete one and back to the settings with `?passkey=<result>`.

import { api, unwrap } from '#lib/api/client.js';
import type { components } from '#lib/api/schema.js';

/** A passkey at the provider. */
export type Passkey = components['schemas']['PasskeyResponse'];

type AuthConfig = components['schemas']['AuthConfigResponse'];

/** How adding or deleting a passkey went, as the server reports it in `?passkey=`. */
export type PasskeyResult =
	'added' | 'cancelled' | 'failed' | 'other_account' | 'deleted' | 'kept' | 'delete_failed';

const RESULTS: readonly PasskeyResult[] = [
	'added',
	'cancelled',
	'failed',
	'other_account',
	'deleted',
	'kept',
	'delete_failed'
];

/** Handled by the server, which redirects to the identity provider. */
export const ADD_PASSKEY_URL = '/api/v1/auth/add-passkey';

/** Handled by the server too; the provider asks before it deletes. */
export function deletePasskeyUrl(passkey: Pick<Passkey, 'id'>): string {
	return `/api/v1/auth/delete-passkey?id=${encodeURIComponent(passkey.id)}`;
}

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

/** The user's passkeys; `null` if this server cannot tell or nobody answers. */
export async function fetchPasskeys(fetcher: typeof fetch = fetch): Promise<Passkey[] | null> {
	try {
		return unwrap(await api(fetcher).GET('/api/v1/me/passkeys'));
	} catch {
		return null;
	}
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
