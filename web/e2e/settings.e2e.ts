import { expect, test } from '@playwright/test';

import {
	ALL_ALLOWED,
	BRUNO,
	CARLA,
	categories,
	problem,
	rome,
	serveGroup,
	SKI_PASS,
	signIn
} from './fake-server.js';

test.use({ locale: 'de-DE' });

const settingsPath = `/groups/${rome.id}/settings`;

test('lets owners rename the group and change what members may do', async ({ page }) => {
	await signIn(page);
	await serveGroup(page, rome);
	let sent: unknown;
	await page.route(`/api/v1/groups/${rome.id}`, (route) => {
		if (route.request().method() !== 'PATCH') return route.fallback();
		sent = route.request().postDataJSON();
		return route.fulfill({ json: { ...rome, name: 'Rom 2028', version: 2 } });
	});
	await page.goto(settingsPath);
	await expect(page).toHaveTitle('Einstellungen – Rom 2027 – Schplitt');

	await page.getByLabel('Name').fill('Rom 2028 ');
	await page.getByLabel('Leute einladen').uncheck();
	await page.getByRole('button', { name: 'Speichern', exact: true }).click();

	await expect(page.getByText('Gespeichert')).toBeVisible();
	expect(sent).toEqual({
		name: 'Rom 2028',
		permissions: {
			membersCanInvite: false,
			membersCanManageMembers: true,
			membersCanEditAllEntries: true
		},
		version: 1
	});
});

test('lets owners limit what AI apps may do in the group', async ({ page }) => {
	await signIn(page);
	await serveGroup(page, { ...rome, aiAccess: 'editAll' });
	let sent: unknown;
	await page.route(`/api/v1/groups/${rome.id}`, (route) => {
		if (route.request().method() !== 'PATCH') return route.fallback();
		sent = route.request().postDataJSON();
		return route.fulfill({ json: { ...rome, aiAccess: 'read', version: 2 } });
	});
	await page.goto(settingsPath);

	const slider = page.getByLabel('Was KI-Apps in der Gruppe dürfen');
	await expect(slider).toHaveAttribute('aria-valuetext', 'Auch Einträge anderer ändern');
	await slider.fill('1');
	await expect(slider).toHaveAttribute('aria-valuetext', 'Nur lesen');
	await page.getByRole('button', { name: 'Speichern', exact: true }).click();

	await expect(page.getByText('Gespeichert')).toBeVisible();
	expect(sent).toEqual({ aiAccess: 'read', version: 1 });
	await expect(slider).toHaveValue('1');
});

test('hides the AI setting for servers that do not know it', async ({ page }) => {
	await signIn(page);
	await serveGroup(page, rome);
	await page.goto(settingsPath);
	await expect(page.getByLabel('Leute einladen')).toBeVisible();
	await expect(page.getByLabel('Was KI-Apps in der Gruppe dürfen')).toHaveCount(0);
});

test('explains why the currency cannot change any more', async ({ page }) => {
	await signIn(page);
	await serveGroup(page, rome);
	await page.route(`/api/v1/groups/${rome.id}`, (route) =>
		route.request().method() === 'PATCH'
			? problem(route, 409, 'base_currency_locked')
			: route.fallback()
	);
	await page.goto(settingsPath);

	await page.getByLabel('Währung der Gruppe').selectOption('CHF');
	await page.getByRole('button', { name: 'Speichern', exact: true }).click();
	await expect(page.getByRole('alert')).toContainText('schon Ausgaben oder Zahlungen');
});

test('shows members the settings without letting them change them', async ({ page }) => {
	await signIn(page);
	await serveGroup(page, { ...rome, me: BRUNO });
	await page.goto(settingsPath);

	await expect(page.getByText('Nur Admins ändern diese Einstellungen.')).toBeVisible();
	await expect(page.getByLabel('Name')).toBeDisabled();
	await expect(page.getByRole('button', { name: 'Speichern', exact: true })).toHaveCount(0);
	await expect(page.getByRole('button', { name: 'Gruppe löschen' })).toHaveCount(0);
	await expect(page.getByRole('button', { name: 'Gruppe verlassen' })).toBeVisible();
});

test('leaves the group after asking', async ({ page }) => {
	await signIn(page);
	await serveGroup(page, rome);
	await page.route('/api/v1/groups', (route) => route.fulfill({ json: [] }));
	let left = '';
	await page.route(`/api/v1/groups/${rome.id}/members/*`, (route) => {
		left = new URL(route.request().url()).pathname;
		return route.fulfill({ status: 204 });
	});
	await page.goto(settingsPath);

	await page.getByRole('button', { name: 'Gruppe verlassen' }).click();
	const confirm = page.getByRole('alertdialog', { name: '„Rom 2027“ verlassen?' });
	await confirm.getByRole('button', { name: 'Gruppe verlassen' }).click();
	await expect(page).toHaveURL('/');
	expect(left).toBe(`/api/v1/groups/${rome.id}/members/${rome.me}`);
});

test('deletes the group after asking', async ({ page }) => {
	await signIn(page);
	await serveGroup(page, rome);
	await page.route('/api/v1/groups', (route) => route.fulfill({ json: [] }));
	let deleted = '';
	await page.route(`/api/v1/groups/${rome.id}?*`, (route) => {
		deleted = `${route.request().method()} ${new URL(route.request().url()).search}`;
		return route.fulfill({ status: 204 });
	});
	await page.goto(settingsPath);

	await page.getByRole('button', { name: 'Gruppe löschen' }).click();
	const confirm = page.getByRole('alertdialog', { name: '„Rom 2027“ löschen?' });
	await expect(confirm).toContainText('nicht rückgängig');
	await confirm.getByRole('button', { name: 'Gruppe löschen' }).click();
	await expect(page).toHaveURL('/');
	expect(deleted).toBe('DELETE ?version=1');
});

test('adds a category of the group’s own, refusing a name it has', async ({ page }) => {
	await signIn(page);
	await serveGroup(page, rome);
	let listed = categories;
	let sent: unknown;
	await page.route(`/api/v1/groups/${rome.id}/categories`, (route) => {
		if (route.request().method() === 'GET') return route.fulfill({ json: listed });
		sent = route.request().postDataJSON();
		const added = { id: 'new', name: 'Putzmittel', createdBy: rome.me, version: 1 };
		listed = [...listed, added];
		return route.fulfill({ status: 201, json: added });
	});
	await page.goto(settingsPath);

	const own = page.getByRole('region', { name: 'Kategorien' }).getByRole('listitem');
	await expect(own).toHaveText(['Skipass']);
	await page.getByRole('button', { name: 'Neue Kategorie' }).click();
	const dialog = page.getByRole('dialog', { name: 'Kategorie hinzufügen' });
	await dialog.getByLabel('Name').fill('SKIPASS');
	await dialog.getByRole('button', { name: 'Hinzufügen' }).click();
	await expect(dialog).toContainText('schon eine Kategorie mit diesem Namen');
	expect(sent).toBeUndefined();

	await dialog.getByLabel('Name').fill(' Putzmittel ');
	await dialog.getByRole('button', { name: 'Hinzufügen' }).click();
	await expect(dialog).toBeHidden();
	expect(sent).toEqual({ name: 'Putzmittel' });
	await expect(own).toHaveText(['Putzmittel', 'Skipass']);
});

test('renames and deletes a category after asking', async ({ page }) => {
	await signIn(page);
	await serveGroup(page, rome);
	const requests: string[] = [];
	await page.route(`/api/v1/groups/${rome.id}/categories/${SKI_PASS}*`, (route) => {
		const request = route.request();
		const { search } = new URL(request.url());
		requests.push(`${request.method()} ${search} ${request.postData() ?? ''}`.trim());
		return request.method() === 'DELETE'
			? route.fulfill({ status: 204 })
			: route.fulfill({ json: { ...categories[2], name: 'Liftpass', version: 2 } });
	});
	await page.goto(settingsPath);

	await page.getByRole('button', { name: 'Aktionen für Skipass' }).click();
	await page.getByRole('menuitem', { name: 'Umbenennen' }).click();
	const dialog = page.getByRole('dialog', { name: 'Kategorie umbenennen' });
	await dialog.getByLabel('Name').fill('Liftpass');
	await dialog.getByRole('button', { name: 'Speichern', exact: true }).click();
	await expect(dialog).toBeHidden();

	await page.getByRole('button', { name: 'Aktionen für Skipass' }).click();
	await page.getByRole('menuitem', { name: 'Löschen' }).click();
	const confirm = page.getByRole('alertdialog', { name: '„Skipass“ löschen?' });
	await expect(confirm).toContainText('verlieren die Kategorie');
	await confirm.getByRole('button', { name: 'Löschen' }).click();
	await expect(confirm).toBeHidden();
	expect(requests).toEqual(['PATCH  {"name":"Liftpass","version":1}', 'DELETE ?version=1']);
});

test('lets members change only the categories they added', async ({ page }) => {
	await signIn(page);
	const noEditing = { ...ALL_ALLOWED, membersCanEditAllEntries: false };
	await serveGroup(page, { ...rome, me: CARLA, permissions: noEditing });
	await page.goto(settingsPath);
	await expect(page.getByText('Skipass', { exact: true })).toBeVisible();
	await expect(page.getByRole('button', { name: 'Aktionen für Skipass' })).toHaveCount(0);
	// Adding is for everyone.
	await expect(page.getByRole('button', { name: 'Neue Kategorie' })).toBeVisible();

	await serveGroup(page, { ...rome, me: BRUNO, permissions: noEditing });
	await page.reload();
	await expect(page.getByRole('button', { name: 'Aktionen für Skipass' })).toBeVisible();
});
