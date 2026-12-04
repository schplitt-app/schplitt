import { expect, test } from '@playwright/test';

import { problem, signIn } from './fake-server.js';

// German is the base locale.
test.use({ locale: 'de-DE' });

test('offers to sign in when nobody is signed in', async ({ page }) => {
	await signIn(page, null);
	await page.goto('/groups/42?tab=balances');
	await expect(page.getByRole('heading', { name: 'Schplitt' })).toBeVisible();
	await expect(page.getByRole('link', { name: 'Anmelden' })).toHaveAttribute(
		'href',
		'/api/v1/auth/login?return_to=%2Fgroups%2F42%3Ftab%3Dbalances'
	);
});

test('explains a cancelled sign-in', async ({ page }) => {
	await signIn(page, null);
	await page.goto('/?login_error=cancelled');
	await expect(page.getByRole('alert')).toHaveText('Die Anmeldung wurde abgebrochen.');
});

test('offers to try again when the server is unreachable', async ({ page }) => {
	let up = false;
	await page.route('/api/v1/me', (route) => (up ? problem(route, 401) : route.abort()));
	await page.goto('/');
	await expect(page.getByRole('alert')).toHaveText('Server nicht erreichbar.');

	up = true;
	await page.getByRole('button', { name: 'Erneut versuchen' }).click();
	await expect(page.getByRole('link', { name: 'Anmelden' })).toBeVisible();
});

test('tells a server error apart from an unreachable server', async ({ page }) => {
	await page.route('/api/v1/me', (route) => problem(route, 500));
	await page.goto('/');
	await expect(page.getByRole('alert')).toHaveText(
		'Fehler auf dem Server. Versuche es später noch einmal.'
	);
});

test('signs out through a form post from the account menu', async ({ page }) => {
	await signIn(page);
	await page.route('/api/v1/groups', (route) => route.fulfill({ json: [] }));
	let signedOut = false;
	await page.route('/api/v1/auth/logout', (route) => {
		signedOut = route.request().method() === 'POST';
		// The server redirects to the provider; WebKit cannot fake redirects.
		return route.fulfill({ contentType: 'text/html', body: 'signed out' });
	});
	await page.goto('/');

	await page.getByRole('button', { name: 'Konto von Alice' }).click();
	await page.getByRole('menuitem', { name: 'Abmelden' }).click();
	await expect.poll(() => signedOut).toBe(true);
});

test('opens the profile and settings from the account menu', async ({ page }) => {
	await signIn(page);
	await page.route('/api/v1/groups', (route) => route.fulfill({ json: [] }));
	await page.goto('/');

	await page.getByRole('button', { name: 'Konto von Alice' }).click();
	await page.getByRole('menuitem', { name: 'Profil und Einstellungen' }).click();
	await expect(page).toHaveURL('/settings');
	await expect(page.getByRole('heading', { name: 'Profil und Einstellungen' })).toBeVisible();
});
