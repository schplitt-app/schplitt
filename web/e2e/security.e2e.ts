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
	await expect(page.getByRole('link', { name: 'Sicherheit' })).toHaveCount(0);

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
	await page.setViewportSize({ width: 1023, height: 800 });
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

	const section = settingsTopic(page, 'Sicherheit');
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
	await page.getByRole('link', { name: 'Sicherheit' }).click();
	await expect(page.getByRole('link', { name: 'Passkey hinzufügen' })).toBeVisible();
	await expect(page.getByRole('link', { name: 'Passkeys verwalten' })).toHaveCount(0);
});

/** A server that has set everything up. */
async function offerAll(page: Page, methods: object) {
	await page.route('/api/v1/auth-config', (route) =>
		route.fulfill({
			json: {
				issuer: 'https://auth.example/realms/schplitt',
				clientId: 'schplitt-app',
				scopes: ['openid'],
				resourceIndicator: false,
				addPasskeyParameters: { kc_action: 'a' },
				changePasswordParameters: { kc_action: 'b' },
				changeEmailParameters: { kc_action: 'c' },
				addTotpParameters: { kc_action: 'd' }
			}
		})
	);
	await page.route('/api/v1/me/passkeys', (route) => route.fulfill({ json: [] }));
	await page.route('/api/v1/me/sign-in-methods', (route) => route.fulfill({ json: methods }));
}

test('changes password, address and authenticator apps at the provider', async ({ page }) => {
	await signIn(page);
	const id = '00000000-0000-7000-8000-0000000000e1';
	await offerAll(page, {
		hasPassword: true,
		totpApps: [{ id, name: 'Aegis', createdAt: null, deletionParameters: {} }]
	});
	await page.goto('/settings#security');
	const section = settingsTopic(page, 'Sicherheit');
	for (const [name, path] of [
		['Passwort ändern', 'change-password'],
		['Adresse ändern', 'change-email'],
		['App einrichten', 'add-totp'],
		['Aegis löschen', `delete-totp?id=${id}`]
	]) {
		await expect(section.getByRole('link', { name })).toHaveAttribute(
			'href',
			`/api/v1/auth/${path}`
		);
	}

	for (const [query, role, text] of [
		['action=change-password&result=done', 'status', 'Dein neues Passwort gilt'],
		['action=change-email&result=cancelled', 'status', 'Es wurde nichts geändert.'],
		['action=add-totp&result=failed', 'alert', 'Das hat nicht geklappt.'],
		['action=change-password&result=other_account', 'alert', 'gilt für ein anderes Konto']
	] as const) {
		await page.goto(`/settings?${query}#security`);
		await expect(section.getByRole(role).filter({ hasText: text })).toBeInViewport();
	}
});

test('lets accounts without a password set one', async ({ page }) => {
	await signIn(page);
	await offerAll(page, { hasPassword: false, totpApps: [] });
	await page.goto('/settings#security');
	await expect(page.getByRole('link', { name: 'Passwort festlegen' })).toBeVisible();
	await expect(page.getByRole('link', { name: 'Passwort ändern' })).toHaveCount(0);
});

test('links to the account page of other providers', async ({ page }) => {
	await signIn(page);
	const accountUrl = 'https://auth.example/auth/v1/account';
	await page.route('/api/v1/auth-config', (route) =>
		route.fulfill({
			json: { issuer: 'x', clientId: 'x', scopes: [], resourceIndicator: false, accountUrl }
		})
	);
	await page.goto('/settings#security');
	await expect(
		page.getByRole('link', { name: 'Konto beim Anmeldedienst verwalten' })
	).toHaveAttribute('href', accountUrl);
	await expect(page.getByRole('link', { name: 'Passwort ändern' })).toHaveCount(0);
});

test('says so if the server cannot tell the authenticator apps', async ({ page }) => {
	await signIn(page);
	await offerAll(page, {});
	await page.route('/api/v1/me/sign-in-methods', (route) => problem(route, 503));
	await page.goto('/settings#security');
	await expect(page.getByText('lässt sich gerade nicht abrufen')).toBeVisible();
	await expect(page.getByRole('link', { name: 'Beim Anmeldedienst ansehen' })).toHaveAttribute(
		'href',
		/account-security\/signing-in$/
	);
});

function linked(provider: string, name: string, account: string | null, canUnlink: boolean) {
	return {
		provider,
		name,
		linked: account !== null,
		account,
		canUnlink,
		linkParameters: {},
		unlinkParameters: {}
	};
}

test('links an account and unlinks one after asking', async ({ page }) => {
	await signIn(page);
	await offerAll(page, { hasPassword: true, totpApps: [] });
	await page.route('/api/v1/me/linked-accounts', (route) =>
		route.fulfill({
			json: [
				linked('google', 'Google', 'alice@gmail.example', true),
				linked('github', 'GitHub', null, false)
			]
		})
	);
	let posted: string | null = null;
	await page.route('/api/v1/auth/unlink-account', async (route) => {
		posted = route.request().postData();
		await route.fulfill({ contentType: 'text/html', body: 'provider' });
	});
	await page.goto('/settings#security');
	await expect(page.getByText('alice@gmail.example')).toBeVisible();
	await expect(page.getByRole('link', { name: 'GitHub verknüpfen' })).toHaveAttribute(
		'href',
		'/api/v1/auth/link-account?provider=github'
	);

	const unlink = page.getByRole('button', { name: 'Google trennen' });
	await unlink.click();
	const dialog = page.getByRole('alertdialog', { name: 'Google trennen?' });
	await dialog.getByRole('button', { name: 'Abbrechen' }).click();
	expect(posted).toBeNull();
	await unlink.click();
	await dialog.getByRole('button', { name: 'Trennen' }).click();
	await expect(page.getByText('provider')).toBeVisible();
	expect(posted).toBe('provider=google');

	await page.goto('/settings?action=unlink-account&result=done#security');
	await expect(page.getByText('Konto getrennt.')).toBeVisible();
	await page.goto('/settings?action=link-account&result=failed#security');
	await expect(page.getByRole('alert')).toContainText('gehört es schon zu einem anderen');
});

test('keeps the only way to sign in', async ({ page }) => {
	await signIn(page);
	await offerAll(page, { hasPassword: false, totpApps: [] });
	await page.route('/api/v1/me/linked-accounts', (route) =>
		route.fulfill({ json: [linked('google', 'Google', 'alice@gmail.example', false)] })
	);
	await page.goto('/settings#security');
	await expect(page.getByText('Deine einzige Anmeldemöglichkeit.')).toBeVisible();
	await expect(page.getByRole('button', { name: 'Google trennen' })).toHaveCount(0);
});
