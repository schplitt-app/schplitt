import { readFile } from 'node:fs/promises';

import { expect, test } from '@playwright/test';

import {
	ALICE,
	BRUNO,
	CARLA,
	dinner,
	groceries,
	payback,
	rome,
	serveGroup,
	settingsTopic,
	signIn
} from './fake-server.js';

test.use({ locale: 'de-DE' });

const balances = {
	currency: 'EUR',
	balances: [
		{ memberId: ALICE, amount: 3644 },
		{ memberId: BRUNO, amount: 2356 }
	],
	transfers: [{ fromMemberId: BRUNO, toMemberId: ALICE, amount: 2356 }]
};

/** What dinner, groceries and payback add up to. */
const exact = {
	currency: 'EUR',
	balances: [
		{ memberId: ALICE, amount: -2356 },
		{ memberId: BRUNO, amount: 5356 },
		{ memberId: CARLA, amount: -3000 }
	],
	transfers: []
};

test('downloads every entry as CSV, page by page', async ({ page }) => {
	await signIn(page);
	const cursors: (string | null)[] = [];
	// Two pages, newest first, as the server sends them. The first time,
	// the dinner moved meanwhile and is missing, so the sums do not match
	// the balances and it all loads again.
	await serveGroup(
		page,
		rome,
		(url) => {
			const cursor = url.searchParams.get('cursor');
			cursors.push(cursor);
			return cursor === 'next'
				? { entries: cursors.length > 2 ? [dinner] : [], nextCursor: null }
				: { entries: [payback, groceries], nextCursor: 'next' };
		},
		{ balances: exact }
	);
	await page.goto(`/groups/${rome.id}/settings#export`);

	const exportSection = settingsTopic(page, 'Exportieren');
	const [download] = await Promise.all([
		page.waitForEvent('download'),
		exportSection.getByRole('button', { name: 'Tabelle (CSV)' }).click()
	]);
	expect(cursors).toEqual([null, 'next', null, 'next']);
	expect(download.suggestedFilename()).toMatch(/^Rom-2027-\d{4}-\d{2}-\d{2}\.csv$/);

	const csv = await readFile(await download.path(), 'utf8');
	const lines = csv.split('\r\n');
	expect(lines[0]).toMatch(/^\uFEFFDatum;Art;Beschreibung;.*;Betrag in EUR;Alice;/);
	expect(lines.slice(1, 4).map((line) => line.split(';')[2])).toEqual([
		'Abendessen',
		'Coop',
		'Bruno an Alice'
	]);
	expect(lines[4]).toMatch(/^Saldo;/);
});

test('shows a report to print or save as PDF', async ({ page }) => {
	await signIn(page);
	await serveGroup(page, rome, [payback, groceries, dinner], { balances });
	await page.goto(`/groups/${rome.id}/settings#export`);

	await page.getByRole('link', { name: 'Bericht (PDF)' }).click();
	await expect(page).toHaveURL(`/groups/${rome.id}/report`);
	await expect(page).toHaveTitle('Bericht – Rom 2027 – Schplitt');
	await expect(page.getByRole('heading', { level: 1, name: 'Rom 2027' }).last()).toBeVisible();

	const transfers = page.getByRole('region', { name: 'So wird abgerechnet' });
	await expect(transfers).toContainText('Bruno');
	await expect(transfers).toContainText('23,56 €');

	const rows = page.getByRole('region', { name: 'Ausgaben und Zahlungen' }).getByRole('row');
	// The header and three entries, oldest first.
	await expect(rows).toHaveCount(4);
	await expect(rows.nth(1)).toContainText('Abendessen');
	await expect(rows.nth(2)).toContainText('Coop');
	await expect(rows.nth(2)).toContainText('107,12 €');
	await expect(rows.nth(3)).toContainText('Bruno an Alice');

	// Printed, only the report is left.
	await page.emulateMedia({ media: 'print' });
	await expect(page.getByRole('button', { name: 'Drucken oder als PDF speichern' })).toBeHidden();
	await expect(page.getByRole('navigation', { name: /Gruppe/ })).toBeHidden();
	await expect(rows.nth(1)).toBeVisible();
});
