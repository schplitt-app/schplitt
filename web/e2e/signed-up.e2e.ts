import { expect, test } from '@playwright/test';

import { signIn } from './fake-server.js';

test('after signing up, offers the app and the browser', async ({ page }) => {
	await signIn(page, null);
	await page.goto('/signed-up');
	await expect(page.getByRole('heading', { name: 'Your account is ready' })).toBeVisible();
	await expect(page.getByRole('link', { name: 'Open in the app' })).toHaveAttribute(
		'href',
		'schplitt://signed-up'
	);
	await expect(page.getByRole('link', { name: 'Continue in the browser' })).toHaveAttribute(
		'href',
		'/api/v1/auth/login?return_to=%2F'
	);
});

test('a signed-in user continues to the groups', async ({ page }) => {
	await signIn(page);
	await page.goto('/signed-up');
	await expect(page.getByRole('link', { name: 'Continue in the browser' })).toHaveAttribute(
		'href',
		'/'
	);
});
