import { describe, expect, it } from 'vitest';

import { fetchCurrentUser, loginError, loginUrl, returnPath } from './current-user';

const alice = {
	id: '00000000-0000-0000-0000-000000000001',
	displayName: 'Alice',
	email: null,
	locale: 'de',
	defaultCurrency: 'EUR'
};

function answering(status: number, body: unknown = {}): typeof fetch {
	return async () => new Response(JSON.stringify(body), { status });
}

describe('fetchCurrentUser', () => {
	it('returns the signed-in user', async () => {
		expect(await fetchCurrentUser(answering(200, alice))).toEqual(alice);
	});

	it('returns null when nobody is signed in', async () => {
		expect(await fetchCurrentUser(answering(401))).toBeNull();
	});

	it('throws when the server cannot answer', async () => {
		await expect(fetchCurrentUser(answering(503))).rejects.toMatchObject({ status: 503 });
	});
});

describe('loginUrl', () => {
	it('asks to come back to the current page', () => {
		expect(loginUrl('/groups/7')).toBe('/api/v1/auth/login?return_to=%2Fgroups%2F7');
	});
});

describe('returnPath', () => {
	it('keeps the query but drops an old sign-in error', () => {
		expect(returnPath('/groups/7', '?tab=balances&login_error=failed')).toBe(
			'/groups/7?tab=balances'
		);
		expect(returnPath('/', '?login_error=failed')).toBe('/');
	});

	it('drops the note that the account was deleted', () => {
		expect(returnPath('/', '?account_deleted')).toBe('/');
	});
});

describe('loginError', () => {
	it('reads only the reasons the server sends', () => {
		expect(loginError(new URLSearchParams('login_error=cancelled'))).toBe('cancelled');
		expect(loginError(new URLSearchParams('login_error=<script>'))).toBeNull();
		expect(loginError(new URLSearchParams())).toBeNull();
	});
});
