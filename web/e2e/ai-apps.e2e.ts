import { expect, test } from '@playwright/test';

import { signIn } from './fake-server.js';

// German is the base locale.
test.use({ locale: 'de-DE' });

const METADATA = '/.well-known/oauth-protected-resource/mcp';

test('shows the address for AI apps when the server offers it', async ({ page }) => {
	// Browsers in tests differ in clipboard permissions; record instead.
	await page.addInitScript(() => {
		Object.defineProperty(navigator, 'clipboard', {
			value: { writeText: async (text: string) => void (document.body.dataset.copied = text) }
		});
	});
	await signIn(page);
	await page.route(METADATA, (route) =>
		route.fulfill({
			json: {
				resource: 'https://schplitt.example/mcp',
				authorization_servers: ['https://auth.schplitt.example/realms/schplitt'],
				scopes_supported: ['schplitt:agent']
			}
		})
	);
	await page.goto('/settings');

	await expect(page.getByRole('heading', { name: 'KI-App verbinden' })).toBeVisible();
	await expect(page.getByLabel('Adresse für die KI-App')).toHaveValue(
		'https://schplitt.example/mcp'
	);
	await page.getByRole('button', { name: 'Kopieren', exact: true }).click();
	await expect(page.getByRole('button', { name: 'Kopiert' })).toBeVisible();
	await expect(page.locator('body')).toHaveAttribute('data-copied', 'https://schplitt.example/mcp');
});

test('leaves the section out when the server offers no MCP endpoint', async ({ page }) => {
	await signIn(page);
	await page.route(METADATA, (route) => route.fulfill({ status: 404, json: {} }));
	await page.goto('/settings');

	await expect(page.getByRole('heading', { name: 'Zahlungsinfos' })).toBeVisible();
	await expect(page.getByRole('heading', { name: 'KI-App verbinden' })).toBeHidden();
});
