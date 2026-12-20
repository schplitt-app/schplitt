import { expect, test } from '@playwright/test';

import { signIn } from './fake-server.js';

// German is the base locale.
test.use({ locale: 'de-DE' });

test('shows the versions and copies them for a bug report', async ({ page }) => {
	// Firefox and WebKit grant no clipboard access in tests.
	await page.addInitScript(() => {
		Object.defineProperty(navigator, 'clipboard', {
			value: { writeText: async (text: string) => void Object.assign(window, { copied: text }) }
		});
	});
	await signIn(page);
	await page.goto('/settings#about');
	await expect(page.getByText('1.2.3')).toBeVisible();

	await page.getByRole('button', { name: 'Angaben kopieren' }).click();

	await expect(page.getByRole('button', { name: 'Kopiert' })).toBeVisible();
	const copied = await page.evaluate(() => (window as unknown as { copied: string }).copied);
	expect(copied).toContain('Server: 1.2.3');
	expect(copied).not.toMatch(/alice|localhost/i);
});

test('lists the licences of what the app ships', async ({ page }) => {
	await signIn(page);
	await page.goto('/settings#about');
	await page.getByText('Verwendete Pakete und Schriften').click();
	// Part of d3-array's published code, not a module of its own.
	await expect(page.getByText(/internmap\s+2/)).toBeVisible();
	await page.getByText('@fontsource-variable/bricolage-grotesque').click();
	await expect(page.getByText('SIL OPEN FONT LICENSE Version 1.1').first()).toBeVisible();
});

test('tries to load the licences again after a failure', async ({ page }) => {
	await signIn(page);
	await page.route('/licenses.json', (route) => route.abort());
	await page.goto('/settings#about');
	const list = page.getByText('Verwendete Pakete und Schriften');
	await list.click();
	await expect(page.getByText('Die Liste konnte nicht geladen werden.')).toBeVisible();

	await page.unroute('/licenses.json');
	await list.click();
	await list.click();
	await expect(page.getByText(/^\s*svelte\s+5/)).toBeVisible();
});

test('copies without waiting for a server that does not answer', async ({ page }) => {
	await page.addInitScript(() => {
		Object.defineProperty(navigator, 'clipboard', { value: { writeText: async () => {} } });
	});
	await signIn(page);
	await page.route('/api/v1/server-info', () => {});
	await page.goto('/settings#about');
	await page.getByRole('button', { name: 'Angaben kopieren' }).click();
	await expect(page.getByRole('button', { name: 'Kopiert' })).toBeVisible();
});
