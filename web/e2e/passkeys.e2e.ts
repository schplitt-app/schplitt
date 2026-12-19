import { expect, test } from '@playwright/test';

import { signIn } from './fake-server.js';

test.use({ locale: 'de-DE' });

test('offers passkeys only on servers that have set them up', async ({ page }) => {
	await signIn(page);
	await page.goto('/settings');
	await expect(page.getByRole('heading', { name: 'Konto', exact: true })).toBeVisible();
	await expect(page.getByRole('link', { name: 'Passkey hinzufügen' })).toHaveCount(0);

	await page.route('/api/v1/auth-config', (route) =>
		route.fulfill({
			json: {
				issuer: 'https://auth.example/realms/schplitt',
				clientId: 'schplitt-app',
				scopes: ['openid'],
				resourceIndicator: false,
				addPasskeyParameters: { kc_action: 'webauthn-register-passwordless' }
			}
		})
	);
	await page.goto('/settings?passkey=added#passkeys-title');
	await expect(page.getByText('Passkey hinzugefügt.')).toBeInViewport();
	await expect(page.getByRole('link', { name: 'Passkey hinzufügen' })).toHaveAttribute(
		'href',
		'/api/v1/auth/add-passkey'
	);
	await expect(page.getByRole('link', { name: 'Passkeys verwalten' })).toHaveAttribute(
		'href',
		'https://auth.example/realms/schplitt/account/account-security/signing-in'
	);

	await page.goto('/settings?passkey=failed');
	await expect(page.getByRole('alert')).toContainText('konnte nicht hinzugefügt werden');

	await page.goto('/settings?passkey=other_account');
	await expect(page.getByRole('alert')).toContainText('gehört jetzt zu einem anderen Konto');
});
