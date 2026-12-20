import { describe, expect, it } from 'vitest';

import { actionResult, passkeyResult, securityOptions } from './security.js';

const config = {
	issuer: 'https://auth.example/realms/schplitt',
	clientId: 'schplitt-app',
	scopes: ['openid'],
	resourceIndicator: false
};

describe('securityOptions', () => {
	it('offers nothing unless the server has set it up', () => {
		expect(securityOptions(config)).toBeNull();
	});

	it('offers what the server has parameters for', () => {
		expect(
			securityOptions({ ...config, changePasswordParameters: { kc_action: 'UPDATE_PASSWORD' } })
		).toEqual({
			passkeys: false,
			password: true,
			email: false,
			totp: false,
			accountUrl: null,
			credentialsUrl: null
		});
	});

	it('offers the account page of any provider', () => {
		const accountUrl = 'https://auth.example/auth/v1/account';
		expect(securityOptions({ ...config, accountUrl })).toMatchObject({
			password: false,
			accountUrl
		});
	});

	it('links to the passkeys page of Keycloak only', () => {
		const page = 'https://auth.example/realms/schplitt/account/account-security/signing-in';
		const addPasskeyParameters = { kc_action: 'webauthn-register-passwordless' };
		for (const issuer of [config.issuer, `${config.issuer}/`]) {
			expect(securityOptions({ ...config, issuer, addPasskeyParameters })?.credentialsUrl).toBe(
				page
			);
		}
		expect(
			securityOptions({ ...config, addPasskeyParameters: { action: 'add' } })?.credentialsUrl
		).toBeNull();
	});
});

describe('results', () => {
	it('knows only what the server reports', () => {
		expect(passkeyResult(new URLSearchParams('passkey=added'))).toBe('added');
		expect(passkeyResult(new URLSearchParams('passkey=other'))).toBeNull();
		expect(passkeyResult(new URLSearchParams())).toBeNull();

		const result = (query: string) => actionResult(new URLSearchParams(query));
		expect(result('action=change-password&result=done')).toEqual({
			action: 'change-password',
			result: 'done'
		});
		expect(result('action=change-password')).toBeNull();
		expect(result('action=change-password&result=x')).toBeNull();
		expect(result('action=x&result=done')).toBeNull();
	});
});
