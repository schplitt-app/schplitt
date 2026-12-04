import { expect, test, type Page } from '@playwright/test';

import {
	ALICE,
	BRUNO,
	CARLA,
	ALL_ALLOWED,
	problem,
	rome,
	serveGroup,
	signIn
} from './fake-server.js';

// The members page is for narrow screens; from 1024 px the members are in
// the left column (wide-layout.e2e.ts).
test.use({ locale: 'de-DE', viewport: { width: 390, height: 844 } });

const membersPath = `/groups/${rome.id}/members`;

function members(page: Page) {
	return page.getByRole('region', { name: /Mitglieder/ }).getByRole('listitem');
}

const openInvite = {
	id: '00000000-0000-7000-8000-0000000000d1',
	createdBy: BRUNO,
	placeholderId: null,
	maxUses: 5,
	uses: 2,
	createdAt: '2026-11-01T10:00:00Z',
	expiresAt: '2099-11-08T10:00:00Z'
};

test('lists current members with their roles', async ({ page }) => {
	await signIn(page);
	await serveGroup(page, rome);
	await page.goto(membersPath);
	await expect(page).toHaveTitle('Mitglieder – Rom 2027 – Schplitt');

	await expect(members(page)).toHaveCount(3);
	await expect(members(page).nth(0)).toContainText('Alice');
	await expect(members(page).nth(0)).toContainText('Du');
	await expect(members(page).nth(0)).toContainText('Admin');
	await expect(members(page).nth(1)).toContainText('Bruno');
	await expect(members(page).nth(2)).toContainText('Carla');
	await expect(members(page).nth(2)).toContainText('ohne Konto');
	// Removed members only appear next to their balances.
	await expect(page.getByRole('region', { name: /Mitglieder/ })).not.toContainText('Dario');
});

test('adds and renames a placeholder', async ({ page }) => {
	await signIn(page);
	await serveGroup(page, rome);
	const sent: unknown[] = [];
	await page.route(`/api/v1/groups/${rome.id}/members**`, (route) => {
		sent.push({ method: route.request().method(), body: route.request().postDataJSON() });
		return route.fulfill({ status: 200, json: rome.members[2] });
	});
	await page.goto(membersPath);

	await page.getByRole('button', { name: 'Person ohne Konto' }).click();
	const add = page.getByRole('dialog', { name: 'Person ohne Konto hinzufügen' });
	await add.getByRole('button', { name: 'Hinzufügen' }).click();
	await expect(add.getByText('Der Name braucht 1 bis 100 Zeichen.')).toBeVisible();
	await add.getByLabel('Name').fill(' Emil ');
	await add.getByRole('button', { name: 'Hinzufügen' }).click();
	await expect(add).toBeHidden();

	await page.getByRole('button', { name: 'Aktionen für Carla' }).click();
	await page.getByRole('menuitem', { name: 'Umbenennen' }).click();
	const rename = page.getByRole('dialog', { name: 'Umbenennen' });
	await expect(rename.getByLabel('Name')).toHaveValue('Carla');
	await rename.getByLabel('Name').fill('Carla M.');
	await rename.getByRole('button', { name: 'Speichern' }).click();
	await expect(rename).toBeHidden();

	expect(sent).toEqual([
		{ method: 'POST', body: { displayName: 'Emil' } },
		{ method: 'PATCH', body: { displayName: 'Carla M.', version: 1 } }
	]);
});

test('makes a member an admin and removes one after asking', async ({ page }) => {
	await signIn(page);
	await serveGroup(page, rome);
	const sent: string[] = [];
	await page.route(`/api/v1/groups/${rome.id}/members/${BRUNO}**`, (route) => {
		const request = route.request();
		sent.push(`${request.method()} ${new URL(request.url()).search} ${request.postData() ?? ''}`);
		return request.method() === 'DELETE'
			? route.fulfill({ status: 204 })
			: route.fulfill({ json: { ...rome.members[1], role: 'owner' } });
	});
	await page.goto(membersPath);

	await page.getByRole('button', { name: 'Aktionen für Bruno' }).click();
	await page.getByRole('menuitem', { name: 'Zum Admin machen' }).click();
	await expect.poll(() => sent.length).toBe(1);

	await page.getByRole('button', { name: 'Aktionen für Bruno' }).click();
	await page.getByRole('menuitem', { name: 'Entfernen' }).click();
	const confirm = page.getByRole('alertdialog', { name: 'Bruno entfernen?' });
	await expect(confirm).toContainText('Saldo bleiben erhalten');
	await confirm.getByRole('button', { name: 'Entfernen' }).click();
	await expect(confirm).toBeHidden();

	expect(sent).toEqual(['PATCH  {"role":"owner","version":1}', 'DELETE ?version=1 ']);
});

test('says why the last admin cannot step down', async ({ page }) => {
	await signIn(page);
	await serveGroup(page, rome);
	await page.route(`/api/v1/groups/${rome.id}/members/${ALICE}`, (route) =>
		problem(route, 409, 'last_owner')
	);
	await page.goto(membersPath);

	await page.getByRole('button', { name: 'Aktionen für Alice' }).click();
	await page.getByRole('menuitem', { name: 'Admin-Rechte abgeben' }).click();
	await expect(page.getByRole('alert')).toContainText('braucht einen Admin');
});

test('offers members only what the group allows them', async ({ page }) => {
	await signIn(page);
	const strict = {
		...rome,
		me: BRUNO,
		permissions: { ...ALL_ALLOWED, membersCanInvite: false, membersCanManageMembers: false }
	};
	await serveGroup(page, strict);
	await page.goto(membersPath);

	await expect(members(page)).toHaveCount(3);
	await expect(page.getByRole('button', { name: /Aktionen für/ })).toHaveCount(0);
	await expect(page.getByRole('button', { name: 'Einladen' })).toHaveCount(0);
	await expect(page.getByRole('button', { name: 'Person ohne Konto' })).toHaveCount(0);
	await expect(page.getByRole('heading', { name: 'Offene Einladungen' })).toHaveCount(0);
});

test('creates an invite link to share with a QR code', async ({ page }) => {
	await signIn(page);
	await serveGroup(page, rome);
	let sent: unknown;
	await page.route(`/api/v1/groups/${rome.id}/invites`, (route) => {
		if (route.request().method() !== 'POST') return route.fallback();
		sent = route.request().postDataJSON();
		return route.fulfill({
			status: 201,
			json: { token: 'secret-token', invite: { ...openInvite, createdBy: ALICE, uses: 0 } }
		});
	});
	await page.goto(membersPath);

	await page.getByRole('button', { name: 'Einladen' }).click();
	const dialog = page.getByRole('dialog', { name: 'Leute einladen' });
	await expect(dialog.getByLabel('Gültig für')).toHaveValue('168');
	await dialog.getByLabel('Gültig für').selectOption({ label: '1 Tag' });
	await dialog.getByLabel('Wie oft nutzbar').selectOption({ label: 'Höchstens 5-mal' });
	await dialog.getByRole('button', { name: 'Link erstellen' }).click();

	await expect(dialog.getByRole('textbox', { name: 'Einladungslink' })).toHaveValue(
		'http://localhost:4173/invite#secret-token'
	);
	await expect(dialog.getByRole('img', { name: 'QR-Code mit dem Einladungslink' })).toBeVisible();
	expect(sent).toEqual({ expiresInHours: 24, maxUses: 5, placeholderId: null });
});

test('creates a personal invite for a placeholder', async ({ page }) => {
	await signIn(page);
	await serveGroup(page, rome);
	let sent: unknown;
	await page.route(`/api/v1/groups/${rome.id}/invites`, (route) => {
		if (route.request().method() !== 'POST') return route.fallback();
		sent = route.request().postDataJSON();
		return route.fulfill({
			status: 201,
			json: { token: 't', invite: { ...openInvite, placeholderId: CARLA, maxUses: 1 } }
		});
	});
	await page.goto(membersPath);

	await page.getByRole('button', { name: 'Aktionen für Carla' }).click();
	await page.getByRole('menuitem', { name: 'Persönlich einladen' }).click();
	const dialog = page.getByRole('dialog', { name: 'Carla einladen' });
	await expect(dialog).toContainText('wird zu Carla');
	await expect(dialog.getByLabel('Wie oft nutzbar')).toHaveCount(0);
	await dialog.getByRole('button', { name: 'Link erstellen' }).click();
	await expect(dialog.getByRole('textbox', { name: 'Einladungslink' })).toHaveValue(/\/invite#t$/);
	expect(sent).toEqual({ expiresInHours: 168, maxUses: null, placeholderId: CARLA });
});

test('lists open invites and revokes one', async ({ page }) => {
	await signIn(page);
	const personal = { ...openInvite, id: 'personal', placeholderId: CARLA, maxUses: 1, uses: 0 };
	await serveGroup(page, rome, [], { invites: [openInvite, personal] });
	let revoked = '';
	await page.route(`/api/v1/groups/${rome.id}/invites/*`, (route) => {
		revoked = new URL(route.request().url()).pathname.split('/').pop() ?? '';
		return route.fulfill({ status: 204 });
	});
	await page.goto(membersPath);

	const invites = page.getByRole('region', { name: 'Offene Einladungen' }).getByRole('listitem');
	await expect(invites).toHaveCount(2);
	await expect(invites.nth(0)).toContainText('Einladungslink');
	await expect(invites.nth(0)).toContainText('Von Bruno');
	await expect(invites.nth(0)).toContainText('2 von 5 genutzt');
	await expect(invites.nth(1)).toContainText('Persönlich für Carla');

	await invites.nth(0).getByRole('button', { name: 'Widerrufen' }).click();
	await expect.poll(() => revoked).toBe(openInvite.id);
});
