// How the user signs in belongs to the identity provider (ADR 0002): the
// server sends the browser there to change it and back to the settings,
// with `?passkey=<result>` for passkeys and `?action=<action>&result=<result>`
// for the rest.

import { api, unwrap } from '#lib/api/client.js';
import type { components } from '#lib/api/schema.js';

/** A passkey at the provider. */
export type Passkey = components['schemas']['PasskeyResponse'];
/** The password and the authenticator apps at the provider. */
export type SignInMethods = components['schemas']['SignInMethodsResponse'];

/** A login provider, such as Google, and the user's account there. */
export type LinkedAccount = components['schemas']['LinkedAccountResponse'];

type AuthConfig = components['schemas']['AuthConfigResponse'];

/** How adding or deleting a passkey went, as the server reports it in `?passkey=`. */
const PASSKEY_RESULTS = [
	'added',
	'cancelled',
	'failed',
	'other_account',
	'deleted',
	'kept',
	'delete_failed'
] as const;
export type PasskeyResult = (typeof PASSKEY_RESULTS)[number];

const ACTIONS = [
	'change-password',
	'change-email',
	'add-totp',
	'delete-totp',
	'link-account',
	'unlink-account'
] as const;
const RESULTS = ['done', 'cancelled', 'failed', 'other_account', 'last_sign_in_method'] as const;

/** How another change went. */
export interface ActionResult {
	action: (typeof ACTIONS)[number];
	result: (typeof RESULTS)[number];
}

// Handled by the server, which redirects to the identity provider.
export const ADD_PASSKEY_URL = '/api/v1/auth/add-passkey';
export const CHANGE_PASSWORD_URL = '/api/v1/auth/change-password';
export const CHANGE_EMAIL_URL = '/api/v1/auth/change-email';
export const ADD_TOTP_URL = '/api/v1/auth/add-totp';

/** Takes a form: nobody asks the user after this. */
export const UNLINK_ACCOUNT_ACTION = '/api/v1/auth/unlink-account';

/** The provider asks before it links. */
export function linkAccountUrl({ provider }: { provider: string }): string {
	return `/api/v1/auth/link-account?provider=${encodeURIComponent(provider)}`;
}

/** The provider asks before it deletes. */
export function deletePasskeyUrl({ id }: { id: string }): string {
	return `/api/v1/auth/delete-passkey?id=${encodeURIComponent(id)}`;
}

/** The provider asks before it removes the app. */
export function deleteTotpUrl({ id }: { id: string }): string {
	return `/api/v1/auth/delete-totp?id=${encodeURIComponent(id)}`;
}

/** What this server lets users change at the provider. */
export interface SecurityOptions {
	passkeys: boolean;
	password: boolean;
	email: boolean;
	totp: boolean;
	/** The provider's page for the rest, if the server names it. */
	accountUrl: string | null;
	/** Keycloak's page for passkeys and apps, for those the lists do not show. */
	credentialsUrl: string | null;
}

/** What `config` offers; `null` if there is nothing. */
export function securityOptions(config: AuthConfig): SecurityOptions | null {
	const options: SecurityOptions = {
		passkeys: config.addPasskeyParameters != null,
		password: config.changePasswordParameters != null,
		email: config.changeEmailParameters != null,
		totp: config.addTotpParameters != null,
		accountUrl: config.accountUrl ?? null,
		// `kc_action` is Keycloak's, whose account page is below the issuer.
		credentialsUrl: [config.addPasskeyParameters, config.addTotpParameters].some(
			(parameters) => parameters && 'kc_action' in parameters
		)
			? `${config.issuer.replace(/\/$/, '')}/account/account-security/signing-in`
			: null
	};
	return options.passkeys ||
		options.password ||
		options.email ||
		options.totp ||
		options.accountUrl != null
		? options
		: null;
}

/** The user's passkeys; `null` if this server cannot tell or nobody answers. */
export async function fetchPasskeys(fetcher: typeof fetch = fetch): Promise<Passkey[] | null> {
	try {
		return unwrap(await api(fetcher).GET('/api/v1/me/passkeys'));
	} catch {
		return null;
	}
}

/** `null` if this server cannot tell or nobody answers. */
export async function fetchSignInMethods(
	fetcher: typeof fetch = fetch
): Promise<SignInMethods | null> {
	try {
		return unwrap(await api(fetcher).GET('/api/v1/me/sign-in-methods'));
	} catch {
		return null;
	}
}

/** Every login provider of this server; `null` if it cannot tell or nobody answers. */
export async function fetchLinkedAccounts(
	fetcher: typeof fetch = fetch
): Promise<LinkedAccount[] | null> {
	try {
		return unwrap(await api(fetcher).GET('/api/v1/me/linked-accounts'));
	} catch {
		return null;
	}
}

/** Never keeps the settings from loading: `null` if the server doesn't answer. */
export async function fetchSecurityOptions(
	fetcher: typeof fetch = fetch
): Promise<SecurityOptions | null> {
	try {
		return securityOptions(unwrap(await api(fetcher).GET('/api/v1/auth-config')));
	} catch {
		return null;
	}
}

type Query = Pick<URLSearchParams, 'get'>;

export function passkeyResult(query: Query): PasskeyResult | null {
	const value = query.get('passkey');
	return PASSKEY_RESULTS.find((result) => result === value) ?? null;
}

export function actionResult(query: Query): ActionResult | null {
	const action = ACTIONS.find((known) => known === query.get('action'));
	const result = RESULTS.find((known) => known === query.get('result'));
	return action && result ? { action, result } : null;
}
