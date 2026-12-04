import { expect, test, type Page } from '@playwright/test';

import type { components } from '../src/lib/api/schema.js';
import {
	ALICE,
	BRUNO,
	CARLA,
	GROCERIES,
	RESTAURANTS,
	problem,
	rome,
	serveGroup,
	signIn
} from './fake-server.js';

test.use({ locale: 'de-DE' });

type Statistics = components['schemas']['StatisticsResponse'];

const statisticsPath = `/groups/${rome.id}/statistics`;

const groupStatistics: Statistics = {
	currency: 'EUR',
	total: 50000,
	categories: [
		{ categoryId: RESTAURANTS, amount: 30000 },
		{ categoryId: GROCERIES, amount: 19950 },
		{ categoryId: null, amount: 50 }
	],
	months: [
		{
			month: '2026-08',
			amount: 20000,
			categories: [{ categoryId: RESTAURANTS, amount: 20000 }]
		},
		{
			month: '2026-10',
			amount: 30000,
			categories: [
				{ categoryId: RESTAURANTS, amount: 10000 },
				{ categoryId: GROCERIES, amount: 19950 },
				{ categoryId: null, amount: 50 }
			]
		}
	],
	members: [
		{ memberId: ALICE, paid: 40000, share: 20000 },
		{ memberId: BRUNO, paid: 10000, share: 20000 },
		{ memberId: CARLA, paid: 0, share: 10000 }
	]
};

const myStatistics: Statistics = {
	...groupStatistics,
	total: 20000,
	members: [{ memberId: ALICE, paid: 40000, share: 20000 }]
};

const carlasStatistics: Statistics = {
	...groupStatistics,
	total: 10000,
	members: [{ memberId: CARLA, paid: 0, share: 10000 }]
};

/** Serves the statistics and records each request's query. */
async function serveStatistics(page: Page, answer: (url: URL) => Statistics) {
	const queries: URLSearchParams[] = [];
	await page.route(
		(url) => url.pathname === `/api/v1/groups/${rome.id}/statistics`,
		(route) => {
			const url = new URL(route.request().url());
			queries.push(url.searchParams);
			return route.fulfill({ json: answer(url) });
		}
	);
	return queries;
}

test.beforeEach(async ({ page }) => {
	await page.clock.setFixedTime(new Date('2026-11-15T12:00:00'));
	await signIn(page);
	await serveGroup(page, rome);
});

test('shows where the group’s money went', async ({ page }) => {
	await serveStatistics(page, () => groupStatistics);
	await page.goto(`/groups/${rome.id}`);
	await page.getByRole('link', { name: 'Statistik' }).click();
	await expect(page).toHaveURL(statisticsPath);
	// Loaded: nothing is shown faded.
	await expect(page.locator('[aria-busy="true"]')).toHaveCount(0);

	await expect(page.getByRole('region', { name: 'Ausgaben insgesamt' })).toContainText('500,00 €');

	const categories = page.getByRole('region', { name: 'Nach Kategorie' }).getByRole('listitem');
	await expect(categories).toHaveCount(3);
	await expect(categories.nth(0)).toContainText('Restaurant & Café');
	await expect(categories.nth(0)).toContainText('300,00 €');
	await expect(categories.nth(0)).toContainText('60 %');
	await expect(categories.nth(2)).toContainText('Ohne Kategorie');
	await expect(categories.nth(2)).toContainText('<1 %');

	// The chart has a column per month, September's empty; hovering names one.
	const months = page.getByRole('region', { name: 'Nach Monat' });
	const chart = months.locator('svg').first();
	await chart.scrollIntoViewIfNeeded();
	await expect(chart).toBeVisible();
	const box = await chart.boundingBox();
	if (!box) throw new Error('chart not drawn');
	await page.mouse.move(box.x + box.width - 20, box.y + box.height / 2, { steps: 5 });
	await expect(page.locator('.lc-tooltip-root').getByText('Oktober 2026')).toBeVisible();
	await page.mouse.move(0, 0);

	// The table lists September, which had no spending, too.
	await months.getByText('Als Tabelle').click();
	const rows = months.getByRole('row');
	await expect(rows).toHaveCount(4);
	await expect(rows.nth(1)).toContainText('August 2026');
	await expect(rows.nth(2)).toContainText('September 2026');
	await expect(rows.nth(2)).toContainText('0,00 €');
	await expect(rows.nth(3)).toContainText('300,00 €');

	const people = page.getByRole('region', { name: 'Nach Person' }).getByRole('listitem');
	await expect(people.nth(0)).toContainText('Alice (Du)');
	await expect(people.nth(0)).toContainText(/bezahlt\s*400,00\s€/);
	await expect(people.nth(0)).toContainText(/Anteil\s*200,00\s€/);
	await expect(people.nth(2)).toContainText('Carla');
	await expect(people.nth(2)).toContainText(/bezahlt\s*0,00\s€/);
});

test('narrows the sums to the user, a period and a category', async ({ page }) => {
	const queries = await serveStatistics(page, (url) =>
		url.searchParams.has('member') ? myStatistics : groupStatistics
	);
	await page.goto(statisticsPath);
	await expect(page.getByRole('region', { name: 'Ausgaben insgesamt' })).toContainText('500,00 €');

	await page.getByLabel('Wessen Ausgaben').selectOption({ label: 'Alice (Du)' });
	await expect(page).toHaveURL(`${statisticsPath}?member=${ALICE}`);
	await expect(page.getByRole('region', { name: 'Dein Anteil' })).toContainText('200,00 €');
	await expect(page.getByText('Bezahlt hast du 400,00 €.')).toBeVisible();
	await expect(page.getByRole('region', { name: 'Nach Person' })).toHaveCount(0);
	expect(queries.at(-1)?.get('member')).toBe(ALICE);

	await page.getByLabel('Zeitraum').selectOption({ label: 'Letzter Monat' });
	await expect(page).toHaveURL(`${statisticsPath}?member=${ALICE}&from=2026-10-01&to=2026-10-31`);
	expect(queries.at(-1)?.get('from')).toBe('2026-10-01');
	expect(queries.at(-1)?.get('to')).toBe('2026-10-31');

	await page.getByLabel('Kategorie', { exact: true }).selectOption({ label: 'Ohne Kategorie' });
	await expect(page).toHaveURL(/category=none/);
	expect(queries.at(-1)?.get('category')).toBe('none');

	// Own dates: the period stays "custom" while they are set.
	await page.getByLabel('Zeitraum').selectOption({ label: 'Eigener Zeitraum' });
	await page.getByLabel('Von', { exact: true }).fill('2026-10-05');
	await page.getByLabel('Von', { exact: true }).blur();
	await expect(page).toHaveURL(/from=2026-10-05/);
	await expect(page.getByLabel('Zeitraum')).toHaveValue('custom');

	await page.getByLabel('Zeitraum').selectOption({ label: 'Gesamter Zeitraum' });
	await expect(page).toHaveURL(`${statisticsPath}?member=${ALICE}&category=none`);
	await expect(page.getByLabel('Von', { exact: true })).toHaveCount(0);
});

test('narrows the sums to any member, placeholders and those who left too', async ({ page }) => {
	const queries = await serveStatistics(page, (url) =>
		url.searchParams.get('member') === CARLA ? carlasStatistics : groupStatistics
	);
	await page.goto(statisticsPath);
	const whose = page.getByLabel('Wessen Ausgaben');
	await expect(whose.getByRole('option')).toHaveText([
		'Ganze Gruppe',
		'Alice (Du)',
		'Bruno',
		'Carla',
		'Dario (ausgetreten)'
	]);

	await whose.selectOption({ label: 'Carla' });
	await expect(page).toHaveURL(`${statisticsPath}?member=${CARLA}`);
	expect(queries.at(-1)?.get('member')).toBe(CARLA);
	await expect(page.getByRole('region', { name: 'Anteil von Carla' })).toContainText('100,00 €');
	await expect(page.getByText('Bezahlt hat Carla 0,00 €.')).toBeVisible();
	await expect(page.getByRole('region', { name: 'Nach Person' })).toHaveCount(0);

	// A member the group does not know counts as the whole group.
	await page.goto(`${statisticsPath}?member=00000000-0000-7000-8000-0000000000ff&category=none`);
	await expect(page).toHaveURL(`${statisticsPath}?category=none`);
	await expect(whose).toHaveValue('');
	await expect(page.getByRole('region', { name: 'Ausgaben insgesamt' })).toContainText('500,00 €');
});

test('says when nothing was spent', async ({ page }) => {
	const empty: Statistics = { currency: 'EUR', total: 0, categories: [], months: [], members: [] };
	await serveStatistics(page, () => empty);
	await page.goto(statisticsPath);
	await expect(page.getByText('Noch keine Ausgaben. Sobald es welche gibt')).toBeVisible();

	await page.getByLabel('Zeitraum').selectOption({ label: 'Dieses Jahr' });
	await expect(page.getByText('Keine Ausgaben dafür.')).toBeVisible();
	await expect(page.getByRole('region', { name: 'Nach Kategorie' })).toHaveCount(0);
});

test('shows the error page when the server refuses the filter', async ({ page }) => {
	await page.route(
		(url) => url.pathname === `/api/v1/groups/${rome.id}/statistics`,
		(route) => problem(route, 422, 'invalid_period')
	);
	await page.goto(`${statisticsPath}?from=2026-10-01&to=2026-09-01`);
	await expect(page.getByText('Bitte prüfe deine Eingaben.')).toBeVisible();
});

test('keeps the period the user picked, until the page is opened without one', async ({ page }) => {
	// In January, "this month" and "this year" have the same dates.
	await page.clock.setFixedTime(new Date('2027-01-20T12:00:00'));
	await serveStatistics(page, () => groupStatistics);
	await page.goto(statisticsPath);

	await page.getByLabel('Zeitraum').selectOption({ label: 'Dieses Jahr' });
	await expect(page).toHaveURL(`${statisticsPath}?from=2027-01-01`);
	await expect(page.getByLabel('Zeitraum')).toHaveValue('this-year');

	await page.getByLabel('Zeitraum').selectOption({ label: 'Eigener Zeitraum' });
	await expect(page.getByLabel('Von', { exact: true })).toHaveValue('2027-01-01');

	// The tab links to the page without filters.
	await page.getByRole('link', { name: 'Statistik', exact: true }).click();
	await expect(page).toHaveURL(statisticsPath);
	await expect(page.getByLabel('Zeitraum')).toHaveValue('all');
	await expect(page.getByLabel('Von', { exact: true })).toHaveCount(0);
});
