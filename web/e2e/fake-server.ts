// Answers the API as the server would; the preview server has none.

import type { Locator, Page, Route } from '@playwright/test';

import type { components } from '../src/lib/api/schema.js';

type Me = components['schemas']['MeResponse'];
type GroupSummary = components['schemas']['GroupSummaryResponse'];
type Group = components['schemas']['GroupResponse'];

export const alice: Me = {
	id: '00000000-0000-7000-8000-000000000001',
	displayName: 'Alice',
	email: null,
	locale: 'de',
	defaultCurrency: 'EUR',
	approved: true,
	admin: false
};

export const ALL_ALLOWED = {
	membersCanInvite: true,
	membersCanManageMembers: true,
	membersCanEditAllEntries: true
};

export const rome: Group = {
	id: '00000000-0000-7000-8000-0000000000a1',
	name: 'Rom 2027',
	baseCurrency: 'EUR',
	permissions: ALL_ALLOWED,
	version: 1,
	me: '00000000-0000-7000-8000-0000000000b1',
	members: [
		{
			id: '00000000-0000-7000-8000-0000000000b1',
			displayName: 'Alice',
			role: 'owner',
			placeholder: false,
			removed: false,
			version: 1
		},
		{
			id: '00000000-0000-7000-8000-0000000000b2',
			displayName: 'Bruno',
			role: 'member',
			placeholder: false,
			removed: false,
			version: 1
		},
		{
			id: '00000000-0000-7000-8000-0000000000b3',
			displayName: 'Carla',
			role: 'member',
			placeholder: true,
			removed: false,
			version: 1
		},
		{
			id: '00000000-0000-7000-8000-0000000000b4',
			displayName: 'Dario',
			role: 'member',
			placeholder: false,
			removed: true,
			version: 2
		}
	]
};

export function summary(group: Group, balance = 0): GroupSummary {
	return {
		id: group.id,
		name: group.name,
		baseCurrency: group.baseCurrency,
		role: 'owner',
		balance,
		version: group.version
	};
}

export function problem(route: Route, status: number, code?: string) {
	return route.fulfill({
		status,
		contentType: 'application/problem+json',
		body: JSON.stringify({ type: 'about:blank', title: 'Error', status, code })
	});
}

/**
 * Signs `user` in (or nobody) and serves the currency list and, unless a
 * test routes it later, the user's groups: Rome, no legal links and no passkeys.
 */
export async function signIn(page: Page, user: Me | null = alice) {
	// No AI apps; unanswered, the preview server would ask port 8080.
	await page.route('/.well-known/oauth-protected-resource/mcp', (route) =>
		route.fulfill({ status: 404 })
	);
	await page.route('/api/v1/auth-config', (route) =>
		route.fulfill({
			json: {
				issuer: 'https://auth.example/realms/schplitt',
				clientId: 'schplitt-app',
				scopes: ['openid'],
				resourceIndicator: false
			}
		})
	);
	await page.route('/api/v1/server-info', (route) => route.fulfill({ json: { version: '1.2.3' } }));
	await page.route('/api/v1/legal-links', (route) => route.fulfill({ json: {} }));
	await page.route('/api/v1/groups', (route) =>
		route.request().method() === 'GET' ? route.fulfill({ json: [summary(rome)] }) : route.fallback()
	);
	await page.route('/api/v1/me', (route) =>
		user ? route.fulfill({ json: user }) : problem(route, 401)
	);
	await page.route('/api/v1/currencies', (route) =>
		route.fulfill({
			json: [
				{ code: 'CHF', minorUnits: 2 },
				{ code: 'EUR', minorUnits: 2 },
				{ code: 'JPY', minorUnits: 0 }
			]
		})
	);
}

type Category = components['schemas']['CategoryResponse'];
type EntryPage = components['schemas']['EntryPageResponse'];
export type Entry = components['schemas']['EntryResponse'];
export type ExpenseEntry = Extract<Entry, { type: 'expense' }>;

export const [ALICE, BRUNO, CARLA, DARIO] = rome.members.map((member) => member.id);

export const GROCERIES = '00000000-0000-7000-8000-000000000001';
export const RESTAURANTS = '00000000-0000-7000-8000-000000000002';
export const SKI_PASS = '00000000-0000-7000-8000-0000000000c1';

export const categories: Category[] = [
	{ id: GROCERIES, key: 'groceries', version: 1 },
	{ id: RESTAURANTS, key: 'restaurants', version: 1 },
	{ id: SKI_PASS, name: 'Skipass', createdBy: BRUNO, version: 1 }
];

/** 90 € for dinner on 1 November 2026, paid by Alice, equally with Bruno and Carla. */
export const dinner: ExpenseEntry = {
	type: 'expense',
	id: '00000000-0000-7000-8000-0000000000e1',
	title: 'Abendessen',
	categoryId: RESTAURANTS,
	spentOn: '2026-11-01',
	amount: 9000,
	currency: 'EUR',
	baseAmount: 9000,
	payers: [{ memberId: ALICE, amount: 9000, baseAmount: 9000 }],
	splitMethod: 'equal',
	shares: [ALICE, BRUNO, CARLA].map((memberId) => ({
		memberId,
		value: null,
		amount: 3000,
		baseAmount: 3000
	})),
	note: null,
	createdBy: ALICE,
	version: 3,
	receiptCount: 0
};

/** 100 CHF of groceries on 2 November, paid by Bruno for Alice and Bruno. */
export const groceries: ExpenseEntry = {
	type: 'expense',
	id: '00000000-0000-7000-8000-0000000000e2',
	title: 'Coop',
	categoryId: GROCERIES,
	spentOn: '2026-11-02',
	amount: 10000,
	currency: 'CHF',
	exchangeRate: '1.0712',
	rateSource: 'ecb',
	baseAmount: 10712,
	payers: [{ memberId: BRUNO, amount: 10000, baseAmount: 10712 }],
	splitMethod: 'shares',
	shares: [
		{ memberId: ALICE, value: 1, amount: 5000, baseAmount: 5356 },
		{ memberId: BRUNO, value: 1, amount: 5000, baseAmount: 5356 }
	],
	note: null,
	createdBy: BRUNO,
	version: 1,
	receiptCount: 0
};

/** Bruno pays Alice 30 € on 3 November. */
export const payback: Entry = {
	type: 'payment',
	id: '00000000-0000-7000-8000-0000000000f1',
	fromMemberId: BRUNO,
	toMemberId: ALICE,
	amount: 3000,
	currency: 'EUR',
	baseAmount: 3000,
	paidOn: '2026-11-03',
	note: 'Bar',
	createdBy: BRUNO,
	version: 1
};

type Balances = components['schemas']['BalancesResponse'];
type Invite = components['schemas']['InviteResponse'];
type Receipt = components['schemas']['ReceiptResponse'];
type Reminder = components['schemas']['ReminderResponse'];

/**
 * Serves the group, its categories, entries, balances, invites and the
 * receipts of its expenses. `entries` answers each list request from its
 * URL; a list comes on one page. Without balances, everyone is settled
 * up; expenses missing in `receipts` have none. `reminders` are those the
 * user sent in the last 24 hours.
 */
export async function serveGroup(
	page: Page,
	group: Group,
	entries: Entry[] | ((url: URL) => EntryPage) = [],
	{
		balances,
		invites = [],
		receipts = {},
		reminders = []
	}: {
		balances?: Balances;
		invites?: Invite[];
		receipts?: Record<string, Receipt[]>;
		reminders?: Reminder[];
	} = {}
) {
	await page.route('/api/v1/receipt-limits', (route) =>
		route.fulfill({ json: { maxBytes: 10 * 1024 * 1024, maxPerExpense: 10, uploadsPerHour: 50 } })
	);
	// Members saved no payment details unless a test serves some.
	await page.route(
		(url) => /\/members\/[^/]+\/payment-details$/.test(url.pathname),
		(route) => problem(route, 404)
	);
	// Receipts have no thumbnail unless a test serves one.
	await page.route(
		(url) => /\/receipts\/[^/]+\/thumbnail$/.test(url.pathname),
		(route) => problem(route, 404, 'no_thumbnail')
	);
	await page.route(
		(url) => /^\/api\/v1\/groups\/[^/]+\/expenses\/[^/]+\/receipts$/.test(url.pathname),
		(route) => {
			const expenseId = new URL(route.request().url()).pathname.split('/')[6];
			return route.fulfill({ json: receipts[expenseId] ?? [] });
		}
	);
	await page.route(`/api/v1/groups/${group.id}`, (route) =>
		route.request().method() === 'GET' ? route.fulfill({ json: group }) : route.fallback()
	);
	await page.route(`/api/v1/groups/${group.id}/balances`, (route) =>
		route.fulfill({
			json: balances ?? { currency: group.baseCurrency, balances: [], transfers: [] }
		})
	);
	await page.route(`/api/v1/groups/${group.id}/reminders`, (route) =>
		route.request().method() === 'GET' ? route.fulfill({ json: { reminders } }) : route.fallback()
	);
	await page.route(`/api/v1/groups/${group.id}/invites`, (route) =>
		route.request().method() === 'GET' ? route.fulfill({ json: invites }) : route.fallback()
	);
	await page.route(`/api/v1/groups/${group.id}/categories`, (route) =>
		route.fulfill({ json: categories })
	);
	await page.route(
		(url) => url.pathname === `/api/v1/groups/${group.id}/entries`,
		(route) => {
			const url = new URL(route.request().url());
			const json = Array.isArray(entries) ? { entries, nextCursor: null } : entries(url);
			return route.fulfill({ json });
		}
	);
}

/** An open settings topic: next to the cards on wide screens, else a modal. */
export function settingsTopic(page: Page, name: string): Locator {
	return page.getByRole('dialog', { name }).or(page.getByRole('region', { name }));
}
