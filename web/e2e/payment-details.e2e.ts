import { expect, test } from '@playwright/test';

import { ALICE, BRUNO, alice, rome, serveGroup, signIn } from './fake-server.js';

test.use({ locale: 'de-DE' });

const NONE = { paypalMe: null, paypalMeLink: null, iban: null, accountHolder: null, wero: null };

test('saves the own payment details, with a link to check', async ({ page }) => {
	let sent: unknown = null;
	let me = { ...alice, paymentDetails: NONE } as typeof alice;
	await signIn(page);
	await page.route('/api/v1/me', (route) => {
		if (route.request().method() === 'PATCH') {
			sent = route.request().postDataJSON();
			me = {
				...alice,
				paymentDetails: {
					paypalMe: 'AliceA1',
					paypalMeLink: 'https://paypal.me/AliceA1',
					iban: 'DE89370400440532013000',
					accountHolder: null,
					wero: '+491701234567'
				}
			};
		}
		return route.fulfill({ json: me });
	});
	await page.goto('/settings#payment-details');

	await page.getByLabel('PayPal.Me-Name').fill('https://www.paypal.me/AliceA1/5EUR');
	await expect(page.getByRole('link', { name: /paypal\.me\/AliceA1/ })).toHaveAttribute(
		'href',
		'https://paypal.me/AliceA1'
	);
	await page.getByLabel('IBAN').fill('DE88 3704 0044 0532 0130 00');
	await page.getByLabel('Wero').fill('0170 1234567');
	await page.getByRole('button', { name: 'Zahlungsinfos speichern' }).click();
	// Checked here first: nothing went to the server.
	await expect(page.getByText('Diese IBAN stimmt nicht.')).toBeVisible();
	await expect(page.getByText(/Gib eine Handynummer mit Ländervorwahl/)).toBeVisible();
	expect(sent).toBeNull();

	await page.getByLabel('IBAN').fill('de89 3704 0044 0532 0130 00');
	await page.getByLabel('Wero').fill('+49 170 1234567');
	await page.getByRole('button', { name: 'Zahlungsinfos speichern' }).click();
	await expect(page.getByRole('dialog')).toBeHidden();
	expect(sent).toEqual({
		paymentDetails: {
			paypalMe: 'https://www.paypal.me/AliceA1/5EUR',
			iban: 'de89 3704 0044 0532 0130 00',
			accountHolder: null,
			wero: '+49 170 1234567'
		}
	});
	// As the server keeps them.
	const card = page.getByRole('link', { name: 'Zahlungsinfos' });
	await expect(card).toContainText('PayPal.Me · IBAN · Wero');
	await card.click();
	await expect(page.getByLabel('PayPal.Me-Name')).toHaveValue('AliceA1');
	await expect(page.getByLabel('IBAN')).toHaveValue('DE89 3704 0044 0532 0130 00');
});

const owes = {
	currency: 'EUR',
	balances: [
		{ memberId: ALICE, amount: -4550 },
		{ memberId: BRUNO, amount: 4550 }
	],
	transfers: [{ fromMemberId: ALICE, toMemberId: BRUNO, amount: 4550 }]
};

test('shows where to pay next to the own transfer', async ({ page }) => {
	await signIn(page);
	await serveGroup(page, rome, [], { balances: owes });
	await page.route(`/api/v1/groups/${rome.id}/members/${BRUNO}/payment-details`, (route) =>
		route.fulfill({
			json: {
				paypalMe: 'BrunoB',
				paypalMeLink: 'https://paypal.me/BrunoB',
				iban: 'DE89370400440532013000',
				accountHolder: 'Bruno Beispiel',
				wero: null
			}
		})
	);
	await page.goto(`/groups/${rome.id}/balances`);

	const payee = page.getByRole('region', { name: 'So möchte Bruno das Geld bekommen' });
	await expect(payee).toContainText('DE89 3704 0044 0532 0130 00');
	await expect(payee).toContainText('Kontoinhaber: Bruno Beispiel');
	await expect(payee.getByRole('link', { name: 'Mit PayPal zahlen' })).toHaveAttribute(
		'href',
		'https://paypal.me/BrunoB'
	);
	await expect(payee.getByRole('button', { name: 'IBAN kopieren' })).toBeVisible();
	await expect(payee.getByRole('button', { name: /Betrag kopieren \(45,50\s€\)/ })).toBeVisible();
	await expect(payee.getByRole('button', { name: 'Wero-Kontakt kopieren' })).toBeHidden();
});

test('shows nothing for members without details', async ({ page }) => {
	await signIn(page);
	await serveGroup(page, rome, [], { balances: owes });
	await page.goto(`/groups/${rome.id}/balances`);

	await expect(page.getByRole('region', { name: 'So wird abgerechnet' })).toContainText('Bruno');
	await expect(page.getByRole('region', { name: /So möchte Bruno/ })).toBeHidden();
});
