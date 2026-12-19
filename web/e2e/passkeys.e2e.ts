import { expect, type Page, test } from '@playwright/test';

import { problem, settingsTopic, signIn } from './fake-server.js';

test.use({ locale: 'de-DE' });

async function offerPasskeys(page: Page) {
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
}

test('offers passkeys only on servers that have set them up', async ({ page }) => {
	await signIn(page);
	await page.goto('/settings');
	await expect(page.getByRole('heading', { name: 'Konto', exact: true })).toBeVisible();
	await expect(page.getByRole('link', { name: 'Passkeys' })).toHaveCount(0);

	await offerPasskeys(page);
	await page.route('/api/v1/me/passkeys', (route) => problem(route, 404, 'not_found'));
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

	// Closing the modal takes the result out of the address.
	await page.setViewportSize({ width: 1100, height: 800 });
	await page.getByRole('button', { name: 'Schließen' }).click();
	await expect(page.getByRole('dialog')).toBeHidden();
	await expect(page).toHaveURL('/settings');
});

test('lists the passkeys and deletes them at the provider', async ({ page }) => {
	await signIn(page);
	await offerPasskeys(page);
	const id = '00000000-0000-7000-8000-0000000000f1';
	const deletionParameters = { kc_action: 'x' };
	await page.route('/api/v1/me/passkeys', (route) =>
		route.fulfill({
			json: [
				{ id, name: 'Handy', createdAt: '2026-12-19T12:00:00Z', deletionParameters },
				{ id: id.replace('f1', 'f2'), name: null, createdAt: null, deletionParameters }
			]
		})
	);
	await page.goto('/settings?passkey=deleted#passkeys-title');

	const section = settingsTopic(page, 'Passkeys');
	await expect(section.getByRole('status')).toContainText('Passkey gelöscht.');
	await expect(section.getByRole('listitem')).toHaveCount(2);
	await expect(section.getByRole('listitem').first()).toContainText('Hinzugefügt am 19.12.2026');
	await expect(section.getByRole('link', { name: 'Handy löschen' })).toHaveAttribute(
		'href',
		`/api/v1/auth/delete-passkey?id=${id}`
	);
	await expect(section.getByRole('link', { name: 'Passkey ohne Namen löschen' })).toBeVisible();
	// The list replaces the provider's own page ...
	await expect(page.getByRole('link', { name: 'Passkeys verwalten' })).toHaveCount(0);
	// ... which is still the way to a passkey on another account.
	for (const result of ['other_account', 'delete_failed']) {
		await page.goto(`/settings?passkey=${result}`);
		await expect(page.getByRole('link', { name: 'Passkeys verwalten' })).toBeVisible();
	}

	// The settings do not wait for the provider.
	await page.route('/api/v1/me/passkeys', () => {});
	await page.goto('/settings');
	await page.getByRole('link', { name: 'Passkeys' }).click();
	await expect(page.getByRole('link', { name: 'Passkey hinzufügen' })).toBeVisible();
	await expect(page.getByRole('link', { name: 'Passkeys verwalten' })).toHaveCount(0);
});
