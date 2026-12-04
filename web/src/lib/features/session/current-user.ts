// The web session (ADR 0002): the server signs the browser in at the
// identity provider and keeps a session cookie; this code never sees a token.

import { ApiError } from '#lib/api/client.js';
import type { components } from '#lib/api/schema.js';

/** The signed-in user, as `GET /api/v1/me` returns it. */
export type CurrentUser = components['schemas']['MeResponse'];

/** Why the last sign-in did not work, as the server reports it in `?login_error=`. */
export type LoginError = 'cancelled' | 'failed' | 'unavailable';

const LOGIN_ERRORS: readonly LoginError[] = ['cancelled', 'failed', 'unavailable'];

/** Target of the sign-out form; a form post sends the `Origin` the server checks. */
export const LOGOUT_ACTION = '/api/v1/auth/logout';

/**
 * The signed-in user, or `null` if nobody is signed in. Throws an ApiError
 * for other answers, and fetch's TypeError if the server is unreachable.
 */
export async function fetchCurrentUser(fetcher: typeof fetch = fetch): Promise<CurrentUser | null> {
	const response = await fetcher('/api/v1/me', { headers: { accept: 'application/json' } });
	if (response.status === 401) {
		return null;
	}
	if (!response.ok) {
		throw new ApiError(response.status, await response.json().catch(() => undefined));
	}
	return (await response.json()) as CurrentUser;
}

/** Where to send the browser to sign in; afterwards it returns to `returnTo`. */
export function loginUrl(returnTo: string): string {
	return `/api/v1/auth/login?return_to=${encodeURIComponent(returnTo)}`;
}

/** The current page to return to after signing in, without an old `login_error`. */
export function returnPath(pathname: string, search: string): string {
	const query = new URLSearchParams(search);
	query.delete('login_error');
	query.delete(ACCOUNT_DELETED);
	const rest = query.toString();
	return rest ? `${pathname}?${rest}` : pathname;
}

/** Set on the page the browser lands on after deleting the account. */
export const ACCOUNT_DELETED = 'account_deleted';

export function loginError(query: Pick<URLSearchParams, 'get'>): LoginError | null {
	const reason = query.get('login_error');
	return LOGIN_ERRORS.find((error) => error === reason) ?? null;
}
