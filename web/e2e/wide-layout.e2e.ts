import { expect, test } from '@playwright/test';

import { dinner, groceries, rome, serveGroup, signIn, summary } from './fake-server.js';

test.use({ locale: 'de-DE' });

const groupPath = `/groups/${rome.id}`;
const tessin = { ...rome, id: '00000000-0000-7000-8000-0000000000f2', name: 'Tessin' };

test.describe('on a phone', () => {
	test.use({ viewport: { width: 390, height: 844 } });

	test('leads back to all groups and opens forms in a dialog', async ({ page }) => {
		await signIn(page);
		await serveGroup(page, rome, [groceries, dinner]);
		await page.goto(groupPath);

		await expect(page.getByRole('navigation', { name: 'Deine Gruppen' })).toBeHidden();
		// The same tabs as in the app.
		await expect(
			page.getByRole('navigation', { name: 'Bereiche der Gruppe' }).getByRole('link')
		).toHaveText(['Ausgaben', 'Salden', 'Statistik', 'Mitglieder']);
		await page.getByRole('button', { name: /Abendessen/ }).click();
		await expect(page.getByRole('dialog', { name: 'Ausgabe bearbeiten' })).toBeVisible();
		await expect(page.getByRole('button', { name: 'Speichern' })).toBeInViewport();
		await page.getByRole('button', { name: 'Schließen' }).click();

		// Without the left column, the members are a tab.
		await page.getByRole('link', { name: 'Mitglieder', exact: true }).click();
		await expect(page).toHaveTitle('Mitglieder – Rom 2027 – Schplitt');

		await page.getByRole('link', { name: 'Alle Gruppen' }).click();
		await expect(page).toHaveTitle('Deine Gruppen – Schplitt');
		await expect(page.getByRole('link', { name: /Rom 2027/ })).toBeVisible();
	});
});

test.describe('between 1024 and 1280 pixels', () => {
	test.use({ viewport: { width: 1100, height: 800 } });

	test('keeps the balances as a tab, the members on the left', async ({ page }) => {
		await signIn(page);
		await serveGroup(page, rome);
		await page.goto(groupPath);

		await expect(
			page.getByRole('navigation', { name: 'Bereiche der Gruppe' }).getByRole('link')
		).toHaveText(['Ausgaben', 'Salden', 'Statistik']);
		await expect(
			page.getByRole('region', { name: /Mitglieder/ }).getByRole('listitem')
		).toHaveCount(3);
		await page.getByRole('link', { name: /Abrechnen/ }).click();
		await expect(page).toHaveTitle('Salden – Rom 2027 – Schplitt');
	});

	test('keeps "Add" and the buttons of a form in view', async ({ page }) => {
		// Low enough for the list to scroll.
		await page.setViewportSize({ width: 1100, height: 300 });
		await signIn(page);
		await serveGroup(page, rome, [groceries, dinner]);
		await page.goto(groupPath);

		// "Add" stays at the top while the list scrolls.
		await expect(page.getByRole('button', { name: /Abendessen/ })).toBeVisible();
		await page.evaluate(() => window.scrollTo(0, document.body.scrollHeight));
		await expect.poll(() => page.evaluate(() => window.scrollY)).toBeGreaterThan(0);
		await expect(
			page.getByRole('button', { name: 'Ausgabe oder Zahlung eintragen' })
		).toBeInViewport();

		await page.setViewportSize({ width: 1100, height: 500 });
		await page.getByRole('button', { name: /Abendessen/ }).click();
		const dialog = page.getByRole('dialog', { name: 'Ausgabe bearbeiten' });
		const save = dialog.getByRole('button', { name: 'Speichern' });
		await expect(save).toBeInViewport();

		await dialog.getByLabel('Notiz').scrollIntoViewIfNeeded();
		await expect(save).toBeInViewport();
		// Flush with the dialog's bottom edge: nothing of the form shows below it.
		const edges = await save.evaluate((node) => ({
			footer: node.parentElement!.getBoundingClientRect().bottom,
			dialog: node.closest('[role="dialog"]')!.getBoundingClientRect().bottom
		}));
		expect(Math.abs(edges.footer - edges.dialog)).toBeLessThanOrEqual(1);
		await dialog.press('Escape');

		// Saved from far below, an empty form shows its first problem.
		await page.getByRole('button', { name: 'Ausgabe oder Zahlung eintragen' }).click();
		const create = page.getByRole('dialog', { name: 'Ausgabe erfassen' });
		await create.getByLabel('Notiz').scrollIntoViewIfNeeded();
		await create.getByRole('button', { name: 'Speichern' }).click();
		await expect(create.getByLabel('Wofür?')).toBeFocused();
		await expect(create.getByLabel('Wofür?')).toBeInViewport();
	});
});

test.describe('on a wide screen', () => {
	test.use({ viewport: { width: 1440, height: 900 } });

	test('starts with the last group, the groups on the left', async ({ page }) => {
		await signIn(page);
		await page.route('/api/v1/groups', (route) =>
			route.fulfill({ json: [summary(rome), summary(tessin)] })
		);
		await serveGroup(page, rome);
		await serveGroup(page, tessin);

		// No list of its own: the first group opens.
		await page.goto('/');
		await expect(page).toHaveURL(groupPath);
		await expect(page.getByRole('heading', { level: 1, name: 'Rom 2027' })).toBeVisible();
		const groups = page.getByRole('navigation', { name: 'Deine Gruppen' });
		await expect(groups.getByRole('link', { name: /Rom 2027/ })).toHaveAttribute(
			'aria-current',
			'page'
		);
		await expect(page.getByRole('link', { name: 'Alle Gruppen' })).toBeHidden();

		await groups.getByRole('link', { name: /Tessin/ }).click();
		await expect(page.getByRole('heading', { level: 1, name: 'Tessin' })).toBeVisible();
		await expect(groups.getByRole('link', { name: /Rom 2027/ })).not.toHaveAttribute(
			'aria-current'
		);

		// The logo leads to the group opened last.
		await page.getByRole('link', { name: 'Schplitt', exact: true }).click();
		await expect(page).toHaveURL(`/groups/${tessin.id}`);
	});

	test('fits an expense split by percent into the dialog', async ({ page }) => {
		// Just wide enough for three columns, with a long name.
		await page.setViewportSize({ width: 1280, height: 900 });
		await signIn(page);
		const longName = rome.members.map((member, index) =>
			index === 0 ? { ...member, displayName: 'Alexandra-Charlotte Mustermann' } : member
		);
		await serveGroup(page, { ...rome, members: longName }, [groceries, dinner]);
		await page.goto(groupPath);
		await page.getByRole('button', { name: /Abendessen/ }).click();
		const panel = page.getByRole('dialog', { name: 'Ausgabe bearbeiten' });
		await panel.getByText('Prozent', { exact: true }).click();

		// Nothing sticks out, so the dialog does not scroll sideways.
		const body = panel.locator('.overflow-y-auto');
		const overflow = await body.evaluate((node) => node.scrollWidth - node.clientWidth);
		expect(overflow).toBe(0);
	});

	test('offers a new group while there is none', async ({ page }) => {
		await signIn(page);
		await page.route('/api/v1/groups', (route) => route.fulfill({ json: [] }));
		await page.goto('/');

		await expect(
			page.getByText('Noch keine Gruppe. Leg eine an oder lass dich einladen.')
		).toBeVisible();
		await expect(page.getByRole('button', { name: 'Neue Gruppe' })).toBeVisible();
	});

	test('lists the members on the left, activity and settings by the name', async ({ page }) => {
		await signIn(page);
		await serveGroup(page, rome);
		await page.route(
			(url) => url.pathname === `/api/v1/groups/${rome.id}/activities`,
			(route) =>
				route.fulfill({ json: { activities: [], nextCursor: null, members: [], categories: [] } })
		);
		await page.goto(groupPath);

		const tabs = page.getByRole('navigation', { name: 'Bereiche der Gruppe' });
		await expect(tabs.getByRole('link')).toHaveText(['Ausgaben', 'Statistik']);

		const members = page.getByRole('region', { name: /Mitglieder/ });
		await expect(members.getByRole('listitem')).toHaveCount(3);
		await expect(members.getByRole('button', { name: 'Einladen' })).toBeVisible();
		await members.getByRole('button', { name: 'Aktionen für Bruno' }).click();
		await expect(page.getByRole('menuitem', { name: 'Zum Admin machen' })).toBeVisible();
		await page.keyboard.press('Escape');

		// The members and balances pages are for narrower screens.
		await page.goto(`${groupPath}/members`);
		await expect(page).toHaveURL(groupPath);
		await page.goto(`${groupPath}/balances`);
		await expect(page).toHaveURL(groupPath);

		await expect(page.getByRole('link', { name: 'Mitglieder', exact: true })).toBeHidden();
		await page.getByRole('link', { name: 'Verlauf' }).click();
		await expect(page).toHaveTitle('Verlauf – Rom 2027 – Schplitt');
		await expect(page.getByRole('link', { name: 'Verlauf' })).toHaveAttribute(
			'aria-current',
			'page'
		);

		await page.getByRole('link', { name: 'Einstellungen' }).click();
		await expect(page).toHaveTitle('Gruppeneinstellungen – Rom 2027 – Schplitt');
		// Their own heading instead of the group's and its tabs.
		await expect(
			page.getByRole('heading', { level: 1, name: 'Gruppeneinstellungen' })
		).toBeVisible();
		await expect(page.getByRole('navigation', { name: 'Bereiche der Gruppe' })).toBeHidden();
		// The members stay next to every page of the group.
		await expect(members.getByRole('listitem')).toHaveCount(3);

		// Pressed again, the settings close.
		await page.getByRole('link', { name: 'Einstellungen' }).click();
		await expect(page).toHaveURL(groupPath);
		await expect(page.getByRole('heading', { level: 1, name: 'Rom 2027' })).toBeVisible();
	});

	test('leads back from the activity to the tab it was opened from', async ({ page }) => {
		await signIn(page);
		await serveGroup(page, rome, [groceries, dinner]);
		await page.route(
			(url) => url.pathname === `/api/v1/groups/${rome.id}/activities`,
			(route) =>
				route.fulfill({ json: { activities: [], nextCursor: null, members: [], categories: [] } })
		);
		await page.goto(`${groupPath}?q=coop`);

		await page.getByRole('link', { name: 'Verlauf' }).click();
		await expect(page.getByRole('heading', { level: 1, name: 'Verlauf' })).toBeVisible();
		await page.getByRole('link', { name: 'Verlauf' }).click();
		await expect(page).toHaveURL(`${groupPath}?q=coop`);

		await page.getByRole('link', { name: 'Einstellungen' }).click();
		await page.getByRole('main').getByRole('link', { name: 'Rom 2027' }).click();
		await expect(page).toHaveURL(`${groupPath}?q=coop`);
	});

	test('edits an entry in a dialog, with the balances beside the list', async ({ page }) => {
		await signIn(page);
		await serveGroup(page, rome, [groceries, dinner]);
		await page.goto(groupPath);

		const balances = page.getByRole('complementary', { name: 'Salden' });
		await expect(balances.getByRole('heading', { name: 'Salden' })).toBeVisible();
		await expect(balances.getByText('Du bist quitt.')).toBeVisible();

		await page.getByRole('button', { name: /Abendessen/ }).click();
		const dialog = page.getByRole('dialog', { name: 'Ausgabe bearbeiten' });
		await expect(dialog).toBeVisible();
		// The buttons stay at the bottom of the dialog, however long the form.
		await expect(dialog.getByRole('button', { name: 'Speichern' })).toBeInViewport();

		await dialog.press('Escape');
		await expect(dialog).toBeHidden();
		await expect(balances.getByRole('heading', { name: 'Salden' })).toBeVisible();

		await page.getByRole('button', { name: 'Ausgabe oder Zahlung eintragen' }).click();
		await expect(page.getByRole('dialog', { name: 'Ausgabe erfassen' })).toBeVisible();
	});
});
