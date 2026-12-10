import { expect, test, type Page } from '@playwright/test';

import {
	ALICE,
	BRUNO,
	CARLA,
	RESTAURANTS,
	dinner,
	groceries,
	payback,
	problem,
	rome,
	serveGroup,
	signIn,
	type ExpenseEntry
} from './fake-server.js';

test.use({ locale: 'de-DE' });

const groupPath = `/groups/${rome.id}`;
const DAY = /^\d{4}-\d{2}-\d{2}$/;

function entries(page: Page) {
	return page.getByRole('region', { name: 'Ausgaben und Zahlungen' }).getByRole('listitem');
}

/** The rows that open an entry, newest first. */
function rows(page: Page) {
	return page.getByRole('region', { name: 'Ausgaben und Zahlungen' }).locator('ul > li > button');
}

test('shows expenses and payments newest first with what they mean for the user', async ({
	page
}) => {
	await signIn(page);
	await serveGroup(page, rome, [payback, groceries, { ...dinner, receiptCount: 2 }]);
	await page.goto(groupPath);

	await expect(rows(page)).toHaveCount(3);
	await expect(rows(page).nth(0)).toContainText('Zahlung');
	await expect(rows(page).nth(0)).toContainText('Bruno an dich');
	await expect(rows(page).nth(0)).toContainText('30,00 €');

	// Abroad: the base amount, what was paid, and the user's share.
	await expect(rows(page).nth(1)).toContainText('Coop');
	await expect(rows(page).nth(1)).toContainText('Bruno hat bezahlt');
	await expect(rows(page).nth(1)).toContainText('107,12 €');
	await expect(rows(page).nth(1)).toContainText('bezahlt in 100,00 CHF');
	await expect(rows(page).nth(1)).toContainText('dein Anteil 53,56 €');

	await expect(rows(page).nth(2)).toContainText('Abendessen');
	await expect(rows(page).nth(2)).toContainText('Du hast bezahlt');
	await expect(rows(page).nth(2)).toContainText('du bekommst 60,00 €');
	await expect(rows(page).nth(2)).toContainText('2 Belege');
	await expect(rows(page).nth(1)).not.toContainText('Beleg');
});

test('invites to add the first expense', async ({ page }) => {
	await signIn(page);
	await serveGroup(page, rome);
	await page.goto(groupPath);
	await expect(page.getByText('Noch keine Ausgaben.')).toBeVisible();
});

test('loads older entries page by page', async ({ page }) => {
	await signIn(page);
	await serveGroup(page, rome, (url) =>
		url.searchParams.get('cursor') === 'older'
			? { entries: [dinner], nextCursor: null }
			: { entries: [payback], nextCursor: 'older' }
	);
	await page.goto(groupPath);

	await expect(rows(page)).toHaveCount(1);
	await page.getByRole('button', { name: 'Ältere laden' }).click();
	await expect(rows(page)).toHaveCount(2);
	await expect(rows(page).nth(1)).toContainText('Abendessen');
	await expect(page.getByRole('button', { name: 'Ältere laden' })).toHaveCount(0);
});

test('filters by text, category and person through the URL', async ({ page }) => {
	await signIn(page);
	const asked: URLSearchParams[] = [];
	await serveGroup(page, rome, (url) => {
		asked.push(url.searchParams);
		const q = url.searchParams.get('q');
		const category = url.searchParams.get('category');
		const list = [payback, groceries, dinner].filter(
			(entry) =>
				(!q || (entry.type === 'expense' && entry.title.toLowerCase().includes(q))) &&
				(!category || (entry.type === 'expense' && entry.categoryId === category))
		);
		return { entries: list, nextCursor: null };
	});
	await page.goto(groupPath);
	await expect(rows(page)).toHaveCount(3);

	const search = page.getByRole('searchbox', { name: 'Suchen' });
	await search.fill('coop');
	await expect(page).toHaveURL(`${groupPath}?q=coop`);
	await expect(rows(page)).toHaveCount(1);
	await expect(search).toBeFocused();

	await page.getByRole('button', { name: 'Filter' }).click();
	await page.getByLabel('Kategorie').selectOption({ label: 'Restaurant & Café' });
	await expect(page).toHaveURL(`${groupPath}?q=coop&category=${RESTAURANTS}`);
	await expect(page.getByText('Nichts gefunden.')).toBeVisible();

	await page.getByRole('button', { name: 'Filter zurücksetzen' }).click();
	await expect(page).toHaveURL(groupPath);
	await expect(rows(page)).toHaveCount(3);
	await expect(search).toHaveValue('');

	await page.goto(`${groupPath}?member=${BRUNO}&from=2026-11-02`);
	await expect(page.getByLabel('Person')).toHaveValue(BRUNO);
	await expect(page.getByLabel('Von', { exact: true })).toHaveValue('2026-11-02');
	expect(asked.at(-1)?.get('member')).toBe(BRUNO);
	expect(asked.at(-1)?.get('from')).toBe('2026-11-02');
});

test('keeps what is typed while a search is under way', async ({ page }) => {
	await signIn(page);
	const asked: string[] = [];
	await serveGroup(page, rome, [dinner]);
	await page.route(
		(url) => url.pathname === `/api/v1/groups/${rome.id}/entries`,
		async (route) => {
			const q = new URL(route.request().url()).searchParams.get('q') ?? '';
			asked.push(q);
			// A slow server: the answer comes while the user types on.
			if (q) await new Promise((resolve) => setTimeout(resolve, 600));
			return route.fulfill({ json: { entries: [dinner], nextCursor: null } });
		}
	);
	await page.goto(groupPath);

	const search = page.getByRole('searchbox', { name: 'Suchen' });
	await search.pressSequentially('abend');
	await page.waitForTimeout(400);
	await search.pressSequentially('essen ');
	await expect(page).toHaveURL(`${groupPath}?q=abendessen`);
	await page.waitForTimeout(800);
	await expect(search).toHaveValue('abendessen ');
	expect(asked.at(-1)).toBe('abendessen');
});

test('adds an expense split by percent', async ({ page }) => {
	await signIn(page);
	let listed = 0;
	await serveGroup(page, rome, () => {
		listed += 1;
		return { entries: [], nextCursor: null };
	});
	let created: Record<string, unknown> | undefined;
	await page.route(`/api/v1/groups/${rome.id}/expenses`, (route) => {
		created = route.request().postDataJSON();
		return route.fulfill({ status: 201, json: dinner });
	});
	await page.goto(groupPath);
	await expect.poll(() => listed).toBe(1);

	await page.getByRole('button', { name: 'Ausgabe oder Zahlung eintragen' }).click();
	const dialog = page.getByRole('dialog', { name: 'Ausgabe erfassen' });

	await dialog.getByRole('button', { name: 'Speichern' }).click();
	await expect(dialog.getByText('Der Titel braucht 1 bis 200 Zeichen.')).toBeVisible();
	await expect(dialog.getByText('Gib einen Betrag über null ein')).toBeVisible();
	expect(created).toBeUndefined();

	await dialog.getByLabel('Wofür?').fill('Pizza');
	await dialog.getByLabel('Betrag', { exact: true }).fill('45');
	await dialog.getByLabel('Kategorie').selectOption({ label: 'Restaurant & Café' });
	await expect(dialog.getByLabel('Bezahlt von')).toHaveValue(ALICE);
	await dialog.getByText('Prozent', { exact: true }).click();
	await dialog.getByLabel('Prozent von Alice (Du)').fill('50');
	await dialog.getByLabel('Prozent von Bruno').fill('30');
	await dialog.getByLabel('Prozent von Carla').fill('');
	await expect(dialog.getByText('Noch 20 % offen.')).toBeVisible();
	await dialog.getByLabel('Prozent von Carla').fill('20');
	await expect(dialog.getByText('22,50 €')).toBeVisible();
	await expect(dialog.getByText('13,50 €')).toBeVisible();
	await expect(dialog.getByText('9,00 €')).toBeVisible();

	await dialog.getByRole('button', { name: 'Speichern' }).click();
	await expect(dialog).toBeHidden();
	expect(created).toEqual({
		title: 'Pizza',
		categoryId: RESTAURANTS,
		spentOn: expect.stringMatching(DAY),
		amount: 4500,
		currency: 'EUR',
		exchangeRate: null,
		payers: [{ memberId: ALICE, amount: 4500 }],
		splitMethod: 'percent',
		shares: [
			{ memberId: ALICE, value: 5000 },
			{ memberId: BRUNO, value: 3000 },
			{ memberId: CARLA, value: 2000 }
		],
		note: null
	});
	// The list asks again.
	await expect.poll(() => listed).toBe(2);
});

test('adds an expense that several members paid', async ({ page }) => {
	await signIn(page);
	const shared: ExpenseEntry = {
		...dinner,
		payers: [
			{ memberId: ALICE, amount: 6000, baseAmount: 6000 },
			{ memberId: BRUNO, amount: 3000, baseAmount: 3000 }
		]
	};
	let listed = 0;
	await serveGroup(page, rome, () => {
		listed += 1;
		return { entries: listed > 1 ? [shared] : [], nextCursor: null };
	});
	let created: Record<string, unknown> | undefined;
	await page.route(`/api/v1/groups/${rome.id}/expenses`, (route) => {
		created = route.request().postDataJSON();
		return route.fulfill({ status: 201, json: shared });
	});
	await page.goto(groupPath);
	await expect.poll(() => listed).toBe(1);

	await page.getByRole('button', { name: 'Ausgabe oder Zahlung eintragen' }).click();
	const dialog = page.getByRole('dialog', { name: 'Ausgabe erfassen' });
	await dialog.getByLabel('Wofür?').fill('Abendessen');
	await dialog.getByLabel('Betrag', { exact: true }).fill('90');
	await dialog.getByLabel('Mehrere haben bezahlt').check();
	const payers = dialog.getByRole('list', { name: 'Zahler' });
	// The one payer takes the whole amount, until others join.
	await expect(payers.getByLabel('Betrag von Alice (Du)')).toHaveValue('90,00');
	await payers.getByRole('checkbox', { name: 'Bruno' }).check();
	await expect(payers.getByLabel('Betrag von Bruno')).toHaveValue('45,00');
	await payers.getByLabel('Betrag von Alice (Du)').fill('100');
	await expect(dialog.getByText('10,00 € zu viel.')).toBeVisible();
	await payers.getByLabel('Betrag von Alice (Du)').fill('60');
	await expect(payers.getByLabel('Betrag von Bruno')).toHaveValue('30,00');
	// Switched off and on again, the payers stay.
	await dialog.getByLabel('Mehrere haben bezahlt').uncheck();
	await dialog.getByLabel('Mehrere haben bezahlt').check();
	await expect(payers.getByLabel('Betrag von Alice (Du)')).toHaveValue('60');
	await expect(payers.getByLabel('Betrag von Bruno')).toHaveValue('30,00');

	await dialog.getByRole('button', { name: 'Speichern' }).click();
	await expect(dialog).toBeHidden();
	expect(created?.payers).toEqual([
		{ memberId: ALICE, amount: 6000 },
		{ memberId: BRUNO, amount: 3000 }
	]);
	await expect(page.getByText('Du und Bruno habt bezahlt')).toBeVisible();
	// Alice paid 60 € and her share is 30 €.
	await expect(page.getByText('du bekommst 30,00 €')).toBeVisible();
});

test('converts a foreign expense with the ECB rate or one typed in', async ({ page }) => {
	await signIn(page);
	await serveGroup(page, rome);
	await page.route(
		(url) => url.pathname === '/api/v1/exchange-rates',
		(route) => {
			const url = new URL(route.request().url());
			if (url.searchParams.get('from') === 'CHF') {
				return route.fulfill({
					json: { from: 'CHF', to: 'EUR', rate: '1.0712', publishedOn: '2026-10-30' }
				});
			}
			return problem(route, 404, 'exchange_rate_unavailable');
		}
	);
	let created: Record<string, unknown> | undefined;
	await page.route(`/api/v1/groups/${rome.id}/expenses`, (route) => {
		created = route.request().postDataJSON();
		return route.fulfill({ status: 201, json: dinner });
	});
	await page.goto(groupPath);

	await page.getByRole('button', { name: 'Ausgabe oder Zahlung eintragen' }).click();
	const dialog = page.getByRole('dialog', { name: 'Ausgabe erfassen' });
	await dialog.getByLabel('Wofür?').fill('Sushi');
	await dialog.getByLabel('Betrag', { exact: true }).fill('100');
	await dialog.getByLabel('Währung', { exact: true }).selectOption('CHF');
	await dialog.getByLabel('Datum').fill('2026-11-02');
	await expect(dialog.getByText('EZB-Kurs vom 30.10.2026: 1 CHF = 1,0712 EUR')).toBeVisible();
	await expect(dialog.getByText('Das sind 107,12 €.')).toBeVisible();

	await dialog.getByLabel('Währung', { exact: true }).selectOption('JPY');
	await dialog.getByLabel('Betrag', { exact: true }).fill('1500');
	await expect(dialog.getByText('Für diesen Tag hat der Server keinen EZB-Kurs.')).toBeVisible();
	await dialog.getByRole('button', { name: 'Speichern' }).click();
	await expect(dialog.getByText('Gib eine Zahl über null ein')).toBeVisible();
	expect(created).toBeUndefined();

	await dialog.getByLabel('Kurs: 1 JPY in EUR').fill('0,0061');
	await expect(dialog.getByText('Das sind 9,15 €.')).toBeVisible();
	await dialog.getByRole('button', { name: 'Speichern' }).click();
	await expect(dialog).toBeHidden();
	expect(created).toMatchObject({
		amount: 1500,
		currency: 'JPY',
		exchangeRate: '0.0061',
		spentOn: '2026-11-02'
	});
});

test('starts every split method with equal parts', async ({ page }) => {
	await signIn(page);
	await serveGroup(page, rome);
	await page.goto(groupPath);

	await page.getByRole('button', { name: 'Ausgabe oder Zahlung eintragen' }).click();
	const dialog = page.getByRole('dialog', { name: 'Ausgabe erfassen' });
	await dialog.getByLabel('Betrag', { exact: true }).fill('5');

	// The first get the cent left over.
	await dialog.getByText('Beträge', { exact: true }).click();
	await expect(dialog.getByLabel('Betrag von Alice (Du)')).toHaveValue('1,67');
	await expect(dialog.getByLabel('Betrag von Bruno')).toHaveValue('1,67');
	await expect(dialog.getByLabel('Betrag von Carla')).toHaveValue('1,66');

	// The amounts follow the total and who takes part.
	await dialog.getByLabel('Betrag', { exact: true }).fill('6');
	await expect(dialog.getByLabel('Betrag von Carla')).toHaveValue('2,00');
	await dialog.getByRole('checkbox', { name: 'Carla' }).uncheck();
	await expect(dialog.getByLabel('Betrag von Alice (Du)')).toHaveValue('3,00');
	await expect(dialog.getByLabel('Betrag von Bruno')).toHaveValue('3,00');

	await dialog.getByText('Prozent', { exact: true }).click();
	await expect(dialog.getByLabel('Prozent von Alice (Du)')).toHaveValue('50');
	await expect(dialog.getByLabel('Prozent von Bruno')).toHaveValue('50');
	await dialog.getByRole('checkbox', { name: 'Carla' }).check();
	await expect(dialog.getByLabel('Prozent von Alice (Du)')).toHaveValue('33,34');
	await expect(dialog.getByLabel('Prozent von Carla')).toHaveValue('33,33');

	await dialog.getByText('Anteile', { exact: true }).click();
	await expect(dialog.getByLabel('Anteile von Bruno')).toHaveValue('1');
	await dialog.getByLabel('Anteile von Alice (Du)').fill('2');
	await dialog.getByLabel('Betrag', { exact: true }).fill('40');
	await expect(dialog.getByText('20,00 €')).toBeVisible();
	await expect(dialog.getByText('10,00 €')).toHaveCount(2);

	// What was typed stays when the total changes; the rest follows it.
	await dialog.getByText('Beträge', { exact: true }).click();
	await dialog.getByLabel('Betrag von Alice (Du)').fill('30');
	await dialog.getByLabel('Betrag', { exact: true }).fill('50');
	await expect(dialog.getByLabel('Betrag von Alice (Du)')).toHaveValue('30');
	await expect(dialog.getByLabel('Betrag von Bruno')).toHaveValue('10,00');

	// Typed values come back with their method; untouched ones start afresh.
	await dialog.getByText('Prozent', { exact: true }).click();
	await expect(dialog.getByLabel('Prozent von Alice (Du)')).toHaveValue('33,34');
	await dialog.getByText('Anteile', { exact: true }).click();
	await expect(dialog.getByLabel('Anteile von Alice (Du)')).toHaveValue('2');
	await dialog.getByText('Beträge', { exact: true }).click();
	await expect(dialog.getByLabel('Betrag von Alice (Du)')).toHaveValue('30');
});

test('shares the rest among the values that are not locked', async ({ page }) => {
	await signIn(page);
	await serveGroup(page, rome);
	await page.goto(groupPath);

	await page.getByRole('button', { name: 'Ausgabe oder Zahlung eintragen' }).click();
	const dialog = page.getByRole('dialog', { name: 'Ausgabe erfassen' });
	await dialog.getByLabel('Betrag', { exact: true }).fill('60');
	await dialog.getByText('Prozent', { exact: true }).click();
	const lock = (name: string) => dialog.getByRole('button', { name: `Wert von ${name} sperren` });

	// A typed value is locked, the others share the rest.
	await dialog.getByLabel('Prozent von Alice (Du)').fill('50');
	await expect(lock('Alice (Du)')).toHaveAttribute('aria-pressed', 'true');
	await expect(dialog.getByLabel('Prozent von Bruno')).toHaveValue('25');
	await expect(dialog.getByLabel('Prozent von Carla')).toHaveValue('25');

	// A value can be locked as it is.
	await lock('Bruno').click();
	await expect(lock('Bruno')).toHaveAttribute('aria-pressed', 'true');
	await dialog.getByLabel('Prozent von Alice (Du)').fill('40');
	await expect(dialog.getByLabel('Prozent von Bruno')).toHaveValue('25');
	await expect(dialog.getByLabel('Prozent von Carla')).toHaveValue('35');

	// With everyone locked, what is open or too much shows.
	await dialog.getByLabel('Prozent von Carla').fill('30');
	await expect(dialog.getByText('Noch 5 % offen.')).toBeVisible();

	// Unlocking gives the value the rest again.
	await lock('Bruno').click();
	await expect(lock('Bruno')).toHaveAttribute('aria-pressed', 'false');
	await expect(dialog.getByLabel('Prozent von Bruno')).toHaveValue('30');
	await expect(dialog.getByText('18,00 €')).toHaveCount(2);

	// Who stops sharing loses the lock; the rest goes to the open values.
	await dialog.getByRole('checkbox', { name: 'Carla' }).uncheck();
	await expect(dialog.getByLabel('Prozent von Bruno')).toHaveValue('60');
	await dialog.getByRole('checkbox', { name: 'Carla' }).check();
	await expect(lock('Carla')).toHaveAttribute('aria-pressed', 'false');
	await expect(dialog.getByLabel('Prozent von Carla')).toHaveValue('30');

	// When the locked values take everything, it says who is left with nothing.
	await dialog.getByLabel('Prozent von Alice (Du)').fill('100');
	await expect(dialog.getByLabel('Prozent von Carla')).toHaveValue('0');
	await expect(
		dialog.getByText(
			'Für Bruno, Carla bleibt nichts übrig. Gib einen Wert frei oder nimm das Häkchen weg.'
		)
	).toBeVisible();

	// A field left empty takes its open part again.
	await dialog.getByLabel('Prozent von Alice (Du)').fill('');
	await expect(dialog.getByLabel('Prozent von Bruno')).toHaveValue('50');
	await dialog.getByLabel('Prozent von Alice (Du)').blur();
	await expect(lock('Alice (Du)')).toHaveAttribute('aria-pressed', 'false');
	await expect(dialog.getByLabel('Prozent von Alice (Du)')).toHaveValue('33,34');
});

test('changes and deletes an expense', async ({ page }) => {
	await signIn(page);
	await serveGroup(page, rome, [dinner]);
	let changed: Record<string, unknown> | undefined;
	let deleted: URL | undefined;
	await page.route(
		(url) => url.pathname === `/api/v1/groups/${rome.id}/expenses/${dinner.id}`,
		(route) => {
			if (route.request().method() === 'PUT') {
				changed = route.request().postDataJSON();
				return route.fulfill({ json: dinner });
			}
			deleted = new URL(route.request().url());
			return route.fulfill({ status: 204 });
		}
	);
	await page.goto(groupPath);

	await rows(page).first().click();
	let dialog = page.getByRole('dialog', { name: 'Ausgabe bearbeiten' });
	await expect(dialog.getByLabel('Wofür?')).toHaveValue('Abendessen');
	await expect(dialog.getByLabel('Betrag', { exact: true })).toHaveValue('90,00');
	await expect(dialog.getByText('Erfasst von Alice')).toBeVisible();
	await dialog.getByLabel('Wofür?').fill('Abendessen am Hafen');
	await dialog.getByRole('checkbox', { name: 'Carla' }).uncheck();
	await expect(dialog.getByText('45,00 €')).toHaveCount(2);
	await dialog.getByRole('button', { name: 'Speichern' }).click();
	await expect(dialog).toBeHidden();
	expect(changed).toMatchObject({
		version: 3,
		title: 'Abendessen am Hafen',
		amount: 9000,
		splitMethod: 'equal',
		shares: [{ memberId: ALICE }, { memberId: BRUNO }]
	});

	await rows(page).first().click();
	dialog = page.getByRole('dialog', { name: 'Ausgabe bearbeiten' });
	await dialog.getByRole('button', { name: 'Löschen' }).click();
	const confirm = page.getByRole('alertdialog', { name: 'Wirklich löschen?' });
	await expect(confirm).toContainText('„Abendessen“ wird für alle in der Gruppe gelöscht.');
	await confirm.getByRole('button', { name: 'Löschen' }).click();
	await expect(dialog).toBeHidden();
	expect(deleted?.searchParams.get('version')).toBe('3');
});

test('says when someone else changed the expense meanwhile', async ({ page }) => {
	await signIn(page);
	await serveGroup(page, rome, [dinner]);
	await page.route(`/api/v1/groups/${rome.id}/expenses/${dinner.id}`, (route) =>
		problem(route, 409, 'version_conflict')
	);
	await page.goto(groupPath);

	await rows(page).first().click();
	const dialog = page.getByRole('dialog', { name: 'Ausgabe bearbeiten' });
	await dialog.getByRole('button', { name: 'Speichern' }).click();
	await expect(dialog.getByRole('alert')).toHaveText(
		'Jemand hat das gerade geändert. Lade die Seite neu und versuche es erneut.'
	);
});

test('records a payment', async ({ page }) => {
	await signIn(page);
	await serveGroup(page, rome);
	let created: Record<string, unknown> | undefined;
	await page.route(`/api/v1/groups/${rome.id}/payments`, (route) => {
		created = route.request().postDataJSON();
		return route.fulfill({ status: 201, json: payback });
	});
	// The list of groups shows the user's balance, so it loads again.
	let groupLists = 0;
	page.on('request', (request) => {
		if (new URL(request.url()).pathname === '/api/v1/groups') groupLists += 1;
	});
	await page.goto(groupPath);

	await page.getByRole('button', { name: 'Ausgabe oder Zahlung eintragen' }).click();
	// The form starts as an expense; the switch makes it a payment.
	await expect(page.getByRole('dialog', { name: 'Ausgabe erfassen' })).toBeVisible();
	await page.getByRole('radio', { name: 'Zahlung' }).click();
	const dialog = page.getByRole('dialog', { name: 'Zahlung erfassen' });
	await expect(dialog).toContainText('Geld, das eine Person einer anderen gegeben hat');
	await expect(dialog.getByLabel('Wer hat gezahlt?')).toHaveValue(ALICE);
	await dialog.getByLabel('An wen?').selectOption(ALICE);
	await dialog.getByLabel('Betrag', { exact: true }).fill('30');
	await dialog.getByRole('button', { name: 'Speichern' }).click();
	await expect(dialog.getByText('Wähle zwei verschiedene Personen.')).toBeVisible();

	await dialog.getByLabel('An wen?').selectOption(CARLA);
	const listsBefore = groupLists;
	await dialog.getByLabel('Notiz').fill('  Bar  ');
	await dialog.getByRole('button', { name: 'Speichern' }).click();
	await expect(dialog).toBeHidden();
	await expect.poll(() => groupLists).toBeGreaterThan(listsBefore);
	expect(created).toEqual({
		fromMemberId: ALICE,
		toMemberId: CARLA,
		amount: 3000,
		currency: 'EUR',
		exchangeRate: null,
		paidOn: expect.stringMatching(DAY),
		note: 'Bar'
	});
});

test('shows the entries of others read-only in strict groups', async ({ page }) => {
	await signIn(page);
	const strict = {
		...rome,
		permissions: { ...rome.permissions, membersCanEditAllEntries: false },
		members: rome.members.map((member) => ({ ...member, role: 'member' as const }))
	};
	await serveGroup(page, strict, [groceries]);
	await page.goto(groupPath);

	await rows(page).first().click();
	const dialog = page.getByRole('dialog', { name: 'Ausgabe bearbeiten' });
	await expect(
		dialog.getByText('Nur Admins und wer die Ausgabe erfasst oder bezahlt hat, dürfen sie ändern.')
	).toBeVisible();
	await expect(dialog.getByLabel('Wofür?')).toBeDisabled();
	await expect(dialog.getByRole('button', { name: 'Speichern' })).toHaveCount(0);
	await expect(dialog.getByRole('button', { name: 'Löschen' })).toHaveCount(0);
	await expect(entries(page)).not.toHaveCount(0);
});
