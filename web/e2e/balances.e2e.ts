import { expect, test, type Page } from '@playwright/test';

import { ALICE, BRUNO, DARIO, rome, serveGroup, signIn } from './fake-server.js';

test.use({ locale: 'de-DE' });

const balances = {
	currency: 'EUR',
	balances: [
		{ memberId: ALICE, amount: 6000 },
		{ memberId: BRUNO, amount: -4500 },
		{ memberId: DARIO, amount: -1500 }
	],
	transfers: [
		{ fromMemberId: DARIO, toMemberId: ALICE, amount: 1500 },
		{ fromMemberId: BRUNO, toMemberId: ALICE, amount: 4500 }
	]
};

/**
 * Opens the group's balances: a tab below 1280 px, as in the app, reached
 * through the user's balance; from there next to the entries.
 */
async function showBalances(page: Page) {
	await page.goto(`/groups/${rome.id}`);
	await expect(page.getByRole('heading', { name: 'Ausgaben und Zahlungen' })).toBeVisible();
	const settle = page.getByRole('link', { name: /Abrechnen/ });
	if (await settle.isVisible()) {
		await settle.click();
		await expect(page).toHaveURL(`/groups/${rome.id}/balances`);
		await expect(page).toHaveTitle('Salden – Rom 2027 – Schplitt');
	}
}

test('shows the user what they get on the group page', async ({ page }) => {
	await signIn(page);
	await serveGroup(page, rome, [], { balances });
	await page.goto(`/groups/${rome.id}`);

	await expect(page.getByText(/Du bekommst\s*60,00\s€/).first()).toBeVisible();
	await showBalances(page);
	await expect(page.getByRole('region', { name: 'So wird abgerechnet' })).toBeVisible();
});

test('lists balances, also of members who left, and how to settle them', async ({ page }) => {
	await signIn(page);
	await serveGroup(page, rome, [], { balances });
	await showBalances(page);

	const rows = page.getByRole('region', { name: 'Salden' }).getByRole('listitem');
	await expect(rows).toHaveCount(4);
	await expect(rows.nth(0)).toHaveText(/Alice \(Du\)\s*bekommt 60,00\s€/);
	await expect(rows.nth(1)).toHaveText(/Carla\s*quitt/);
	await expect(rows.nth(2)).toHaveText(/Dario \(ausgetreten\)\s*schuldet 15,00\s€/);
	await expect(rows.nth(3)).toHaveText(/Bruno\s*schuldet 45,00\s€/);

	const transfers = page.getByRole('region', { name: 'So wird abgerechnet' }).getByRole('listitem');
	await expect(transfers).toHaveCount(2);
	await expect(transfers.nth(0)).toContainText('Dario (ausgetreten)');
	await expect(transfers.nth(0)).toContainText('15,00 €');
	await expect(transfers.nth(1)).toContainText('Bruno');
	await expect(transfers.nth(1)).toContainText('45,00 €');
});

test('records a suggested transfer as a payment', async ({ page }) => {
	await signIn(page);
	await serveGroup(page, rome, [], { balances });
	let sent: unknown;
	await page.route(`/api/v1/groups/${rome.id}/payments`, (route) => {
		sent = route.request().postDataJSON();
		return route.fulfill({ status: 201, json: { id: 'p', version: 1 } });
	});
	await showBalances(page);

	await page
		.getByRole('button', { name: 'Zahlung von Bruno an Alice über 45,00 € erfassen' })
		.click();
	const dialog = page.getByRole('dialog', { name: 'Zahlung erfassen' });
	await expect(dialog.getByLabel('Wer hat gezahlt?')).toHaveValue(BRUNO);
	await expect(dialog.getByLabel('An wen?')).toHaveValue(ALICE);
	await expect(dialog.getByLabel('Betrag')).toHaveValue('45,00');

	const balancesAgain = page.waitForRequest(`/api/v1/groups/${rome.id}/balances`);
	await dialog.getByRole('button', { name: 'Speichern' }).click();
	await expect(dialog).toBeHidden();
	await balancesAgain;
	expect(sent).toMatchObject({
		fromMemberId: BRUNO,
		toMemberId: ALICE,
		amount: 4500,
		currency: 'EUR'
	});
});

test('says when everyone is settled up', async ({ page }) => {
	await signIn(page);
	await serveGroup(page, rome);
	await showBalances(page);
	await expect(page.getByText('Alle sind quitt.')).toBeVisible();
	await expect(page.getByRole('region', { name: 'Salden' }).getByRole('listitem')).toHaveCount(3);
});

test('reminds a member who pays the user, once a day', async ({ page }) => {
	await signIn(page);
	let reminders: { memberId: string; sentAt: string }[] = [];
	await serveGroup(page, rome, [], { balances });
	await page.route(`/api/v1/groups/${rome.id}/reminders`, (route) => {
		if (route.request().method() === 'GET') {
			return route.fulfill({ json: { reminders } });
		}
		expect(route.request().postDataJSON()).toEqual({ memberId: BRUNO });
		reminders = [{ memberId: BRUNO, sentAt: new Date().toISOString() }];
		return route.fulfill({ status: 201, json: { reminders } });
	});
	await showBalances(page);

	const transfers = page.getByRole('region', { name: 'So wird abgerechnet' });
	// Dario left; only Bruno can be reminded.
	await expect(transfers.getByRole('button', { name: /erinnern$/ })).toHaveCount(1);
	await transfers.getByRole('button', { name: 'Bruno an 45,00 € erinnern' }).click();

	await expect(page.getByRole('status')).toHaveText('Erinnerung an Bruno gesendet.');
	await expect(transfers.getByText(/Erinnert vor 1 Minute/)).toBeVisible();
	await expect(transfers.getByRole('button', { name: /erinnern$/ })).toHaveCount(0);
	await expect(page.getByText('Du hast in den letzten 24 Stunden alle erinnert.')).toBeVisible();
});

test('asks everyone to settle up and explains why not again', async ({ page }) => {
	await signIn(page);
	await serveGroup(page, rome, [], { balances });
	await page.route(`/api/v1/groups/${rome.id}/reminders`, (route) =>
		route.request().method() === 'GET'
			? route.fulfill({ json: { reminders: [] } })
			: route.fulfill({
					status: 429,
					headers: { 'retry-after': '3600' },
					contentType: 'application/problem+json',
					json: { title: 'Too many requests', status: 429, code: 'reminded_recently' }
				})
	);
	await showBalances(page);

	await page.getByRole('button', { name: 'Alle um Ausgleich bitten' }).click();

	await expect(
		page.getByText('Du hast diese Person in den letzten 24 Stunden schon erinnert.')
	).toBeVisible();
});

test('shows the balances when the reminders cannot be loaded', async ({ page }) => {
	await signIn(page);
	await serveGroup(page, rome, [], { balances });
	await page.route(`/api/v1/groups/${rome.id}/reminders`, (route) =>
		route.fulfill({ status: 500, json: { title: 'Internal error', status: 500 } })
	);
	await showBalances(page);

	const transfers = page.getByRole('region', { name: 'So wird abgerechnet' });
	await expect(transfers.getByRole('listitem')).toHaveCount(2);
	await expect(transfers.getByRole('button', { name: 'Bruno an 45,00 € erinnern' })).toBeVisible();
});
