import { expect, test } from '@playwright/test';

import { signIn } from './fake-server.js';

// German is the base locale. Routes registered after signIn() win over its.
test.use({ locale: 'de-DE' });

const links = {
	privacyPolicyUrl: 'https://schplitt.example/datenschutz',
	legalNoticeUrl: 'https://schplitt.example/impressum'
};

test('links the operator’s pages on the sign-in page and in the settings', async ({ page }) => {
	await signIn(page, null);
	await page.route('/api/v1/legal-links', (route) => route.fulfill({ json: links }));
	await page.goto('/');
	const legal = page.getByRole('navigation', { name: 'Rechtliches' });
	await expect(legal.getByRole('link', { name: 'Datenschutz' })).toHaveAttribute(
		'href',
		links.privacyPolicyUrl
	);
	await expect(legal.getByRole('link', { name: 'Impressum' })).toHaveAttribute(
		'href',
		links.legalNoticeUrl
	);

	await signIn(page);
	await page.route('/api/v1/legal-links', (route) => route.fulfill({ json: links }));
	await page.goto('/settings#about');
	await expect(
		page.getByRole('navigation', { name: 'Rechtliches' }).getByRole('link', { name: 'Datenschutz' })
	).toBeVisible();
});

test('shows only the pages the server names', async ({ page }) => {
	await signIn(page, null);
	await page.route('/api/v1/legal-links', (route) =>
		route.fulfill({ json: { privacyPolicyUrl: links.privacyPolicyUrl, legalNoticeUrl: null } })
	);
	await page.goto('/');
	const legal = page.getByRole('navigation', { name: 'Rechtliches' });
	await expect(legal.getByRole('link', { name: 'Datenschutz' })).toBeVisible();
	await expect(legal.getByRole('link', { name: 'Impressum' })).toHaveCount(0);
});

test('shows no links when the server names none or fails', async ({ page }) => {
	await signIn(page, null);
	await page.route('/api/v1/legal-links', (route) => route.fulfill({ status: 500 }));
	await page.goto('/');
	await expect(page.getByRole('link', { name: 'Anmelden' })).toBeVisible();
	await expect(page.getByRole('navigation', { name: 'Rechtliches' })).toHaveCount(0);
});
