import { expect, test } from '@playwright/test';

import { alice, problem, signIn } from './fake-server.js';

// German is the base locale.
test.use({ locale: 'de-DE' });

test('changes name and default currency', async ({ page }) => {
	let me = alice;
	let sent: unknown = null;
	await signIn(page);
	await page.route('/api/v1/me', (route) => {
		if (route.request().method() === 'PATCH') {
			sent = route.request().postDataJSON();
			me = { ...me, displayName: 'Ali', defaultCurrency: 'CHF' };
		}
		return route.fulfill({ json: me });
	});
	await page.goto('/settings');

	await page.getByLabel('Name', { exact: true }).fill('  Ali ');
	await page.getByLabel('Standardwährung').selectOption('CHF');
	await page.getByRole('button', { name: 'Speichern', exact: true }).click();

	await expect(page.getByText('Gespeichert')).toBeVisible();
	expect(sent).toEqual({ displayName: 'Ali', defaultCurrency: 'CHF' });
	// The account menu shows the new name.
	await expect(page.getByRole('button', { name: 'Konto von Ali' })).toBeVisible();

	// Typing again is not saved yet.
	await page.getByLabel('Name', { exact: true }).fill('Alina');
	await expect(page.getByText('Gespeichert')).toBeHidden();
});

test('sends only what changed', async ({ page }) => {
	let sent: unknown = null;
	await signIn(page);
	await page.route('/api/v1/me', (route) => {
		if (route.request().method() === 'PATCH') sent = route.request().postDataJSON();
		return route.fulfill({ json: sent ? { ...alice, defaultCurrency: 'JPY' } : alice });
	});
	await page.goto('/settings');

	await page.getByLabel('Standardwährung').selectOption('JPY');
	await page.getByRole('button', { name: 'Speichern', exact: true }).click();
	await expect(page.getByText('Gespeichert')).toBeVisible();
	expect(sent).toEqual({ defaultCurrency: 'JPY' });
});

test('refuses an empty name without asking the server', async ({ page }) => {
	let patched = false;
	await signIn(page);
	await page.route('/api/v1/me', (route) => {
		if (route.request().method() === 'PATCH') patched = true;
		return route.fulfill({ json: alice });
	});
	await page.goto('/settings');

	await page.getByLabel('Name', { exact: true }).fill('   ');
	await page.getByRole('button', { name: 'Speichern', exact: true }).click();
	await expect(page.getByText('Der Name braucht 1 bis 100 Zeichen.')).toBeVisible();
	expect(patched).toBe(false);
});

test('shows why saving failed', async ({ page }) => {
	await signIn(page);
	await page.route('/api/v1/me', (route) =>
		route.request().method() === 'PATCH' ? problem(route, 500) : route.fulfill({ json: alice })
	);
	await page.goto('/settings');

	await page.getByLabel('Name', { exact: true }).fill('Ali');
	await page.getByRole('button', { name: 'Speichern', exact: true }).click();
	await expect(page.getByRole('alert')).toContainText('Fehler');
});

test('remembers the chosen appearance and colour', async ({ page }) => {
	await signIn(page);
	await page.goto('/settings');

	await page.getByRole('radio', { name: 'Dunkel' }).check();
	await page.getByRole('radio', { name: 'Ozean' }).check();
	await expect(page.locator('html')).toHaveClass(/\bdark\b/);
	await expect(page.locator('html')).toHaveAttribute('data-accent', 'ocean');

	await page.reload();
	await expect(page.locator('html')).toHaveClass(/\bdark\b/);
	await expect(page.locator('html')).toHaveAttribute('data-accent', 'ocean');
	await expect(page.getByRole('radio', { name: 'Ozean' })).toBeChecked();

	await page.getByRole('radio', { name: 'Jade' }).check();
	await expect(page.locator('html')).not.toHaveAttribute('data-accent');
});

test('switches the language and back to the browser’s', async ({ page }) => {
	await signIn(page);
	await page.goto('/settings');
	await expect(page.getByRole('radio', { name: 'Automatisch (wie der Browser)' })).toBeChecked();

	// Choosing reloads the page.
	await page.getByRole('radio', { name: 'English' }).click();
	await expect(page.getByRole('heading', { name: 'Profile and settings' })).toBeVisible();
	await expect(page.locator('html')).toHaveAttribute('lang', 'en');

	await page.getByRole('radio', { name: 'Automatic (as the browser)' }).click();
	await expect(page.getByRole('heading', { name: 'Profil und Einstellungen' })).toBeVisible();
	await expect(page.locator('html')).toHaveAttribute('lang', 'de');
});
