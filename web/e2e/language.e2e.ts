import { expect, test } from '@playwright/test';

import { signIn } from './fake-server.js';

test.describe('a browser that asks for a language the app does not speak', () => {
	test.use({ locale: 'fr-FR' });

	test('gets English, like the app and notifications', async ({ page }) => {
		await signIn(page, null);
		await page.goto('/');
		await expect(page.getByRole('link', { name: 'Sign in' })).toBeVisible();
		await expect(page.locator('html')).toHaveAttribute('lang', 'en');
	});
});

test.describe('a browser that asks for German among others', () => {
	test.use({ locale: 'de-AT' });

	test('gets German', async ({ page }) => {
		await signIn(page, null);
		await page.goto('/');
		await expect(page.getByRole('link', { name: 'Anmelden' })).toBeVisible();
	});
});
