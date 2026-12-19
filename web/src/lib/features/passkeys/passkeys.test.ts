import { describe, expect, it } from 'vitest';

import { passkeyOptions, passkeyResult } from './passkeys.js';

const config = {
	issuer: 'https://auth.example/realms/schplitt',
	clientId: 'schplitt-app',
	scopes: ['openid'],
	resourceIndicator: false
};

describe('passkeyOptions', () => {
	it('offers nothing unless the server has set it up', () => {
		expect(passkeyOptions(config)).toBeNull();
	});

	it('links to the account page of Keycloak only', () => {
		const manageUrl = 'https://auth.example/realms/schplitt/account/account-security/signing-in';
		const addPasskeyParameters = { kc_action: 'webauthn-register-passwordless' };
		expect(passkeyOptions({ ...config, addPasskeyParameters })).toEqual({ manageUrl });
		expect(
			passkeyOptions({ ...config, issuer: `${config.issuer}/`, addPasskeyParameters })
		).toEqual({ manageUrl });
		expect(passkeyOptions({ ...config, addPasskeyParameters: { action: 'add' } })).toEqual({
			manageUrl: null
		});
	});
});

describe('passkeyResult', () => {
	it('knows only the results the server reports', () => {
		expect(passkeyResult(new URLSearchParams('passkey=added'))).toBe('added');
		expect(passkeyResult(new URLSearchParams('passkey=other'))).toBeNull();
		expect(passkeyResult(new URLSearchParams())).toBeNull();
	});
});
