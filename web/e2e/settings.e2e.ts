import { expect, test } from '@playwright/test';

import { BUILT_IN_IDS } from '../src/lib/features/categories/built-in-ids.js';

import {
	ALL_ALLOWED,
	BRUNO,
	CARLA,
	categories,
	GROCERIES,
	problem,
	rome,
	serveGroup,
	settingsTopic,
	SKI_PASS,
	signIn
} from './fake-server.js';

test.use({ locale: 'de-DE' });

const settingsPath = `/groups/${rome.id}/settings`;

test('lets owners rename the group', async ({ page }) => {
	await signIn(page);
	let group = rome;
	let sent: unknown;
	await serveGroup(page, rome);
	await page.route(`/api/v1/groups/${rome.id}`, (route) => {
		if (route.request().method() === 'PATCH') {
			sent = route.request().postDataJSON();
			group = { ...rome, name: 'Rom 2028', version: 2 };
		}
		return route.fulfill({ json: group });
	});
	await page.goto(settingsPath);
	await expect(page).toHaveTitle('Gruppeneinstellungen – Rom 2027 – Schplitt');

	const card = page.getByRole('link', { name: 'Allgemein' });
	await card.click();
	await page.getByLabel('Name').fill('Rom 2028 ');
	await page.getByRole('button', { name: 'Speichern', exact: true }).click();

	await expect(page.getByRole('dialog')).toBeHidden();
	await expect(card).toContainText('Rom 2028 · EUR');
	expect(sent).toEqual({ name: 'Rom 2028', version: 1 });
});

test('applies each change to what members may do at once', async ({ page }) => {
	await signIn(page);
	let group = rome;
	const sent: unknown[] = [];
	await serveGroup(page, rome);
	await page.route(`/api/v1/groups/${rome.id}`, async (route) => {
		if (route.request().method() === 'PATCH') {
			const { permissions, version } = route.request().postDataJSON();
			sent.push({ permissions, version });
			// Slow, so the second change is made while the first is on its way.
			await new Promise((resolve) => setTimeout(resolve, 200));
			group = { ...group, permissions, version: group.version + 1 };
		}
		return route.fulfill({ json: group });
	});
	await page.goto(`${settingsPath}#permissions`);

	await page.getByLabel('Leute einladen').uncheck();
	await page.getByLabel('Alle Einträge bearbeiten').uncheck();
	await expect(page.getByText('Gespeichert')).toBeVisible();

	const first = { ...ALL_ALLOWED, membersCanInvite: false };
	expect(sent).toEqual([
		{ permissions: first, version: 1 },
		{ permissions: { ...first, membersCanEditAllEntries: false }, version: 2 }
	]);
	await expect(page.getByLabel('Leute einladen')).not.toBeChecked();
	await expect(page.getByLabel('Alle Einträge bearbeiten')).not.toBeChecked();
	await expect(page.getByLabel('Mitglieder verwalten')).toBeChecked();
});

test('takes a change back that the server refused', async ({ page }) => {
	await signIn(page);
	await serveGroup(page, rome);
	await page.route(`/api/v1/groups/${rome.id}`, (route) =>
		route.request().method() === 'PATCH' ? problem(route, 500) : route.fallback()
	);
	await page.goto(`${settingsPath}#permissions`);

	// Not uncheck(), which would insist on the box staying empty.
	await page.getByLabel('Leute einladen').click();
	await expect(page.getByRole('alert')).toContainText('Fehler');
	await expect(page.getByLabel('Leute einladen')).toBeChecked();
	await expect(page.getByText('Gespeichert')).toHaveCount(0);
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
	await page.goto(`${settingsPath}#permissions`);

	const slider = page.getByLabel('Was KI-Apps in der Gruppe dürfen');
	await expect(slider).toHaveAttribute('aria-valuetext', 'Auch Einträge anderer ändern');
	await slider.fill('1');

	await expect(page.getByText('Gespeichert')).toBeVisible();
	expect(sent).toEqual({ aiAccess: 'read', version: 1 });
	await expect(slider).toHaveAttribute('aria-valuetext', 'Nur lesen');
	await expect(slider).toHaveValue('1');
});

test('hides the AI setting for servers that do not know it', async ({ page }) => {
	await signIn(page);
	await serveGroup(page, rome);
	await page.goto(`${settingsPath}#permissions`);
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
	await page.goto(`${settingsPath}#general`);

	await page.getByLabel('Währung der Gruppe').selectOption('CHF');
	await page.getByRole('button', { name: 'Speichern', exact: true }).click();
	await expect(page.getByRole('alert')).toContainText('schon Ausgaben oder Zahlungen');
});

test('shows members the settings without letting them change them', async ({ page }) => {
	await signIn(page);
	await serveGroup(page, { ...rome, me: BRUNO });
	await page.goto(settingsPath);
	await expect(page.getByRole('button', { name: 'Gruppe löschen' })).toHaveCount(0);
	await expect(page.getByRole('button', { name: 'Gruppe verlassen' })).toBeVisible();

	await page.goto(`${settingsPath}#general`);
	const general = settingsTopic(page, 'Allgemein');
	await expect(general).toContainText('Nur Admins ändern diese Einstellungen.');
	await expect(general).toContainText('Rom 2027');
	await expect(general.getByRole('textbox')).toHaveCount(0);

	await page.goto(`${settingsPath}#permissions`);
	const permissions = settingsTopic(page, 'Rechte');
	await expect(permissions.getByText('Erlaubt', { exact: true })).toHaveCount(3);
	await expect(permissions.getByRole('checkbox')).toHaveCount(0);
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
	await page.goto(`${settingsPath}#categories`);

	const own = settingsTopic(page, 'Kategorien').getByRole('listitem');
	await expect(own).toHaveText(['Lebensmittel', 'Restaurant & Café', 'Skipass']);
	await page.getByRole('button', { name: 'Neue Kategorie' }).click();
	const dialog = page.getByRole('dialog', { name: 'Kategorie hinzufügen' });
	// An older server takes no icons.
	await expect(dialog.getByRole('radio')).toHaveCount(0);
	await dialog.getByLabel('Name').fill('SKIPASS');
	await dialog.getByRole('button', { name: 'Hinzufügen' }).click();
	await expect(dialog).toContainText('schon eine Kategorie mit diesem Namen');
	expect(sent).toBeUndefined();

	await dialog.getByLabel('Name').fill(' Putzmittel ');
	await dialog.getByRole('button', { name: 'Hinzufügen' }).click();
	await expect(dialog).toBeHidden();
	expect(sent).toEqual({ name: 'Putzmittel' });
	await expect(own).toHaveText(['Lebensmittel', 'Restaurant & Café', 'Putzmittel', 'Skipass']);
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
	await page.goto(`${settingsPath}#categories`);

	await page.getByRole('button', { name: 'Aktionen für Skipass' }).click();
	await page.getByRole('menuitem', { name: 'Bearbeiten' }).click();
	const dialog = page.getByRole('dialog', { name: 'Kategorie bearbeiten' });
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

test('deletes a built-in category and brings it back', async ({ page }) => {
	await signIn(page);
	await serveGroup(page, { ...rome, builtInCategoriesDeletable: true });
	// All of them but the one deleted.
	const builtIn = Object.entries(BUILT_IN_IDS).map(([key, id]) => ({ id, key, version: 1 }));
	let deleted = false;
	const requests: string[] = [];
	await page.route(`/api/v1/groups/${rome.id}/categories`, (route) =>
		route.fulfill({ json: builtIn.filter(({ id }) => !deleted || id !== GROCERIES) })
	);
	await page.route(`/api/v1/groups/${rome.id}/categories/${GROCERIES}**`, (route) => {
		const { pathname } = new URL(route.request().url());
		requests.push(`${route.request().method()} ${pathname.split('/').at(-1)}`);
		deleted = route.request().method() === 'DELETE';
		return deleted ? route.fulfill({ status: 204 }) : route.fulfill({ json: builtIn[0] });
	});
	await page.goto(`${settingsPath}#categories`);
	const topic = settingsTopic(page, 'Kategorien');
	await expect(topic.getByText('Gelöschte Kategorien')).toHaveCount(0);

	await page.getByRole('button', { name: 'Aktionen für Lebensmittel' }).click();
	// Built-in categories keep their name.
	await expect(page.getByRole('menuitem')).toHaveText(['Löschen']);
	await page.getByRole('menuitem', { name: 'Löschen' }).click();
	const confirm = page.getByRole('alertdialog', { name: '„Lebensmittel“ löschen?' });
	await expect(confirm).toContainText('bleiben aber ohne Kategorie');
	await confirm.getByRole('button', { name: 'Löschen' }).click();
	await expect(confirm).toBeHidden();

	const gone = topic.getByRole('list', { name: 'Gelöschte Kategorien' });
	await expect(gone.getByRole('listitem')).toContainText(['Lebensmittel']);
	await gone.getByRole('button', { name: 'Lebensmittel wiederherstellen' }).click();
	await expect(gone).toHaveCount(0);
	await expect(page.getByRole('button', { name: 'Aktionen für Lebensmittel' })).toBeVisible();
	expect(requests).toEqual([`DELETE ${GROCERIES}`, 'POST restore']);
});

test('gives a new category an icon where the server takes them', async ({ page }) => {
	await signIn(page);
	await serveGroup(page, { ...rome, builtInCategoriesDeletable: true });
	let sent: unknown;
	await page.route(`/api/v1/groups/${rome.id}/categories`, (route) => {
		if (route.request().method() === 'GET') return route.fulfill({ json: categories });
		sent = route.request().postDataJSON();
		return route.fulfill({
			status: 201,
			json: { id: 'new', name: 'Tanken', icon: 'fuel', createdBy: rome.me, version: 1 }
		});
	});
	await page.goto(`${settingsPath}#categories`);
	await page.getByRole('button', { name: 'Neue Kategorie' }).click();
	const dialog = page.getByRole('dialog', { name: 'Kategorie hinzufügen' });
	await dialog.getByLabel('Name').fill('Tanken');
	await expect(dialog.getByRole('radio', { name: 'Etikett' })).toBeChecked();
	await dialog.getByRole('radio', { name: 'Tankstelle' }).check();
	await expect(dialog.getByRole('radio', { name: 'Etikett' })).not.toBeChecked();
	await dialog.getByRole('button', { name: 'Hinzufügen' }).click();
	await expect(dialog).toBeHidden();
	expect(sent).toEqual({ name: 'Tanken', icon: 'fuel' });
});

test('offers no changes to built-in categories without the right or the server', async ({
	page
}) => {
	await signIn(page);
	// An older server.
	await serveGroup(page, rome);
	await page.goto(`${settingsPath}#categories`);
	await expect(page.getByText('Lebensmittel', { exact: true })).toBeVisible();
	await expect(page.getByRole('button', { name: 'Aktionen für Lebensmittel' })).toHaveCount(0);
	await expect(page.getByText('Gelöschte Kategorien')).toHaveCount(0);

	await serveGroup(page, {
		...rome,
		me: CARLA,
		permissions: { ...ALL_ALLOWED, membersCanEditAllEntries: false },
		builtInCategoriesDeletable: true
	});
	await page.reload();
	await expect(page.getByText('Gelöschte Kategorien')).toBeVisible();
	await expect(page.getByRole('button', { name: 'Aktionen für Lebensmittel' })).toHaveCount(0);
	await expect(page.getByRole('button', { name: /wiederherstellen/ })).toHaveCount(0);
});

test('lets members change only the categories they added', async ({ page }) => {
	await signIn(page);
	const noEditing = { ...ALL_ALLOWED, membersCanEditAllEntries: false };
	await serveGroup(page, { ...rome, me: CARLA, permissions: noEditing });
	await page.goto(`${settingsPath}#categories`);
	await expect(page.getByText('Skipass', { exact: true })).toBeVisible();
	await expect(page.getByRole('button', { name: 'Aktionen für Skipass' })).toHaveCount(0);
	// Adding is for everyone.
	await expect(page.getByRole('button', { name: 'Neue Kategorie' })).toBeVisible();

	await serveGroup(page, { ...rome, me: BRUNO, permissions: noEditing });
	await page.reload();
	await expect(page.getByRole('button', { name: 'Aktionen für Skipass' })).toBeVisible();
});
