import { expect, test } from '@playwright/test';

import { BRUNO, dinner, rome, serveGroup, signIn } from './fake-server.js';

test.use({ locale: 'de-DE', timezoneId: 'Europe/Berlin' });

const changed = {
	id: 12,
	at: '2026-11-21T13:05:00Z',
	actorId: BRUNO,
	event: 'changed',
	objectId: dinner.id,
	before: { ...dinner, amount: 8000, baseAmount: 8000 },
	after: { ...dinner },
	changes: ['amount']
};

const joined = {
	id: 5,
	at: '2026-11-20T09:00:00Z',
	actorId: BRUNO,
	event: 'joined',
	objectId: BRUNO,
	before: null,
	after: { type: 'member', name: 'Bruno', role: 'member', placeholder: false },
	changes: []
};

test('shows who changed what, and loads older activities', async ({ page }) => {
	await signIn(page);
	await serveGroup(page, rome);
	const cursors: (string | null)[] = [];
	await page.route(
		(url) => url.pathname === `/api/v1/groups/${rome.id}/activities`,
		(route) => {
			const cursor = new URL(route.request().url()).searchParams.get('cursor');
			cursors.push(cursor);
			return route.fulfill({
				json:
					cursor === '12'
						? { activities: [joined], nextCursor: null, members: [], categories: [] }
						: { activities: [changed], nextCursor: '12', members: [], categories: [] }
			});
		}
	);
	await page.goto(`/groups/${rome.id}`);
	await page.getByRole('link', { name: 'Verlauf' }).click();
	await expect(page).toHaveURL(`/groups/${rome.id}/activity`);
	await expect(page).toHaveTitle('Verlauf – Rom 2027 – Schplitt');

	const items = page.getByRole('region', { name: 'Verlauf' }).getByRole('listitem');
	await expect(items.first()).toContainText('Ausgabe geändert: „Abendessen“');
	await expect(items.first()).toContainText(/Betrag:\s*80,00\s€\s*→\s*90,00\s€/);
	await expect(items.first()).toContainText('von Bruno · 14:05');

	await page.getByRole('button', { name: 'Ältere laden' }).click();
	await expect(page.getByText('Beigetreten: Bruno')).toBeVisible();
	// Bruno joined on his own; the line does not name him twice.
	await expect(items.last()).not.toContainText('von Bruno');
	await expect(page.getByRole('button', { name: 'Ältere laden' })).toBeHidden();
	expect(cursors).toEqual([null, '12']);
});

test('says when nothing happened yet', async ({ page }) => {
	await signIn(page);
	await serveGroup(page, rome);
	await page.route(`/api/v1/groups/${rome.id}/activities`, (route) =>
		route.fulfill({ json: { activities: [], nextCursor: null, members: [], categories: [] } })
	);
	await page.goto(`/groups/${rome.id}/activity`);
	await expect(page.getByText('Noch keine Änderungen.', { exact: false })).toBeVisible();
});
