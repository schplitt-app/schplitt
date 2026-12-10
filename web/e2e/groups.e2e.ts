import { expect, test } from '@playwright/test';

import { ALL_ALLOWED, alice, problem, rome, serveGroup, signIn, summary } from './fake-server.js';

test.use({ locale: 'de-DE' });

test('invites to create the first group', async ({ page }) => {
	await signIn(page);
	await page.route('/api/v1/groups', (route) => route.fulfill({ json: [] }));
	await page.goto('/');
	await expect(page.getByRole('heading', { name: 'Deine Gruppen' })).toBeVisible();
	await expect(
		page.getByText('Noch keine Gruppe. Leg eine an oder lass dich einladen.')
	).toBeVisible();
});

test('lists the groups and opens one', async ({ page }) => {
	await signIn(page);
	await page.route('/api/v1/groups', (route) =>
		route.fulfill({
			json: [
				summary(rome, 4550),
				{ ...summary(rome, -1200), id: 'other', name: 'Tessin', baseCurrency: 'JPY' },
				{ ...summary(rome), id: 'third', name: 'WG' }
			]
		})
	);
	await serveGroup(page, rome);
	await page.goto('/');

	// What the user gets or owes in each group, in its currency.
	await expect(page.getByRole('link', { name: /Rom 2027/ })).toContainText(/Du bekommst 45,50\s€/);
	await expect(page.getByRole('link', { name: /Tessin/ })).toContainText(/Du schuldest 1\.200\s¥/);
	await expect(page.getByRole('link', { name: /WG/ })).toContainText('Du bist quitt');
	await page.getByRole('link', { name: /Rom 2027/ }).click();
	await expect(page).toHaveURL(`/groups/${rome.id}`);
	await expect(page.getByRole('heading', { level: 1, name: 'Rom 2027' })).toBeVisible();
	await expect(page).toHaveTitle('Rom 2027 – Schplitt');
	await expect(page.getByText('Abrechnung in Euro (EUR)')).toBeVisible();
	await expect(page.getByRole('link', { name: 'Ausgaben', exact: true })).toHaveAttribute(
		'aria-current',
		'page'
	);
	await expect(page.getByText('Du bist quitt.')).toBeVisible();
	// Back to the list: wide-layout.e2e.ts.
});

test('creates a group in the chosen currency and opens it', async ({ page }) => {
	await signIn(page, { ...alice, defaultCurrency: 'CHF' });
	await serveGroup(page, { ...rome, name: 'Tessin', baseCurrency: 'JPY' });
	let created: unknown;
	await page.route('/api/v1/groups', (route) => {
		if (route.request().method() === 'POST') {
			created = route.request().postDataJSON();
			return route.fulfill({
				status: 201,
				json: { ...rome, name: 'Tessin', baseCurrency: 'JPY', permissions: ALL_ALLOWED }
			});
		}
		return route.fulfill({ json: [] });
	});
	await page.goto('/');

	await page.getByRole('button', { name: 'Neue Gruppe' }).click();
	const dialog = page.getByRole('dialog', { name: 'Gruppe anlegen' });
	const currency = dialog.getByLabel('Währung der Gruppe');
	await expect(currency).toHaveValue('CHF');

	await dialog.getByRole('button', { name: 'Gruppe anlegen' }).click();
	await expect(dialog.getByText('Der Name braucht 1 bis 100 Zeichen.')).toBeVisible();
	expect(created).toBeUndefined();

	await dialog.getByLabel('Name').fill('  Tessin ');
	await currency.selectOption('JPY');
	await dialog.getByRole('button', { name: 'Gruppe anlegen' }).click();

	await expect(page.getByRole('heading', { level: 1, name: 'Tessin' })).toBeVisible();
	expect(created).toEqual({ name: 'Tessin', baseCurrency: 'JPY' });
});

test('says why creating a group failed and keeps the dialog open', async ({ page }) => {
	await signIn(page);
	await page.route('/api/v1/groups', (route) =>
		route.request().method() === 'POST' ? problem(route, 401) : route.fulfill({ json: [] })
	);
	await page.goto('/');

	await page.getByRole('button', { name: 'Neue Gruppe' }).click();
	const dialog = page.getByRole('dialog', { name: 'Gruppe anlegen' });
	await dialog.getByLabel('Name').fill('Tessin');
	await dialog.getByRole('button', { name: 'Gruppe anlegen' }).click();
	await expect(dialog.getByRole('alert')).toHaveText('Sitzung abgelaufen. Melde dich neu an.');
});

test('explains a group that does not exist', async ({ page }) => {
	await signIn(page);
	await page.route(`/api/v1/groups/${rome.id}**`, (route) => problem(route, 404, 'not_found'));
	await page.goto(`/groups/${rome.id}`);
	await expect(page.getByRole('heading', { name: 'Das hat nicht geklappt' })).toBeVisible();
	await expect(page.getByText('oder du bist kein Mitglied dieser Gruppe')).toBeVisible();
	await expect(page.getByRole('link', { name: 'Zu deinen Gruppen' })).toBeVisible();
});

test('explains an unknown page', async ({ page }) => {
	await signIn(page);
	await page.goto('/nowhere');
	await expect(page.getByText('Diese Seite gibt es nicht.')).toBeVisible();
});
