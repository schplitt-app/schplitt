import { describe as suite, expect, it } from 'vitest';

import type { Category } from '#lib/features/categories/categories.js';
import type { Member } from '#lib/features/groups/groups.js';

import { appendActivities, byDay, describe, type Activity, type Names } from './activity';

function member(id: string, displayName: string, removed = false): Member {
	return { id, displayName, role: 'member', placeholder: false, removed, version: 1 };
}

const names: Names = {
	group: {
		me: 'a',
		baseCurrency: 'EUR',
		members: [member('a', 'Anna'), member('b', 'Ben')]
	},
	page: {
		// Cleo left; only the page still names her.
		members: [{ id: 'c', displayName: 'Cleo', removed: true }],
		categories: [{ id: 'k2', name: 'Skipass', version: 2 } as Category]
	},
	categories: [{ id: 'k1', key: 'restaurants', version: 1 } as Category],
	currencies: [
		{ code: 'EUR', minorUnits: 2 },
		{ code: 'CHF', minorUnits: 2 }
	],
	locale: 'de'
};

const dinner = {
	type: 'expense' as const,
	title: 'Abendessen',
	categoryId: 'k1',
	spentOn: '2026-11-01',
	amount: 9000,
	currency: 'EUR',
	baseAmount: 9000,
	splitMethod: 'equal' as const,
	note: null,
	payers: [{ memberId: 'a', amount: 9000 }],
	shares: [
		{ memberId: 'a', amount: 4500, value: null },
		{ memberId: 'b', amount: 4500, value: null }
	]
};

function activity(fields: Partial<Activity> & Pick<Activity, 'after'>): Activity {
	return {
		id: 1,
		at: '2026-11-21T13:05:00Z',
		actorId: 'b',
		agent: null,
		event: 'changed',
		objectId: 'x',
		before: null,
		changes: [],
		...fields
	};
}

suite('describe', () => {
	it('names what was created, by whom, with amount and payers', () => {
		const line = describe(names, activity({ event: 'created', after: dinner }));
		expect(line.headline).toBe('Ausgabe erfasst: „Abendessen“');
		expect(line.summary).toBe('90,00\u00a0€, bezahlt von Anna');
		expect(line.by).toBe('von Ben');
		expect(line.changes).toEqual([]);
	});

	it('says "von dir" for the user and nothing without an actor', () => {
		expect(describe(names, activity({ actorId: 'a', after: dinner })).by).toBe('von dir');
		expect(describe(names, activity({ actorId: null, after: dinner })).by).toBeNull();
	});

	it('names the AI app or key the change came through', () => {
		const app = { kind: 'app', name: 'Claude (claude.ai)' } as const;
		expect(describe(names, activity({ agent: app, after: dinner })).by).toBe(
			'von Ben über Claude (claude.ai)'
		);
		const key = { kind: 'key', name: null } as const;
		expect(describe(names, activity({ actorId: 'a', agent: key, after: dinner })).by).toBe(
			'von dir über einen KI-Schlüssel'
		);
	});

	it('lists every changed field with its old and new value', () => {
		const after = {
			...dinner,
			title: 'Pizza',
			categoryId: 'k2',
			spentOn: '2026-11-02',
			amount: 10000,
			currency: 'CHF',
			exchangeRate: '1.0712',
			baseAmount: 10712,
			splitMethod: 'shares' as const,
			note: 'Mit Dessert',
			payers: [
				{ memberId: 'a', amount: 6000 },
				{ memberId: 'c', amount: 4000 }
			],
			shares: [
				{ memberId: 'a', amount: 6667, value: 2 },
				{ memberId: 'b', amount: 3333, value: 1 }
			]
		};
		const line = describe(
			names,
			activity({
				before: dinner,
				after,
				changes: ['title', 'category', 'date', 'amount', 'payers', 'shares', 'note']
			})
		);
		expect(line.headline).toBe('Ausgabe geändert: „Pizza“');
		expect(line.summary).toBeNull();
		expect(line.changes).toEqual([
			{ label: 'Titel', before: '„Abendessen“', after: '„Pizza“' },
			{ label: 'Kategorie', before: 'Restaurant & Café', after: 'Skipass' },
			{ label: 'Datum', before: '01.11.2026', after: '02.11.2026' },
			{ label: 'Betrag', before: '90,00\u00a0€', after: '100,00\u00a0CHF (107,12\u00a0€)' },
			{
				label: 'Bezahlt von',
				before: 'Anna',
				after: 'Anna 60,00\u00a0CHF, Cleo (ausgetreten) 40,00\u00a0CHF'
			},
			{ label: 'Aufgeteilt auf', before: 'Anna, Ben · Gleich', after: 'Anna 2, Ben 1 · Anteile' },
			{ label: 'Notiz', before: 'keine', after: '„Mit Dessert“' }
		]);
	});

	it('shows percent and exact values as such', () => {
		const percent = describe(
			names,
			activity({
				before: dinner,
				after: {
					...dinner,
					splitMethod: 'percent',
					shares: [
						{ memberId: 'a', amount: 3000, value: 3333 },
						{ memberId: 'b', amount: 6000, value: 6667 }
					]
				},
				changes: ['shares']
			})
		);
		expect(percent.changes[0].after).toBe('Anna 33,33 %, Ben 66,67 % · Prozent');
	});

	it('describes payments, members, categories and settings', () => {
		const payment = {
			type: 'payment' as const,
			fromMemberId: 'b',
			toMemberId: 'a',
			amount: 3000,
			currency: 'EUR',
			baseAmount: 3000,
			paidOn: '2026-11-03',
			note: null
		};
		const deleted = describe(names, activity({ event: 'deleted', after: payment }));
		expect(deleted.headline).toBe('Zahlung gelöscht: Ben an Anna');
		expect(deleted.summary).toBe('30,00\u00a0€');

		const placeholder = {
			type: 'member' as const,
			name: 'Cleo',
			role: 'member' as const,
			placeholder: true
		};
		expect(
			describe(names, activity({ event: 'removed', objectId: 'c', after: placeholder })).headline
		).toBe('Entfernt: Cleo (ausgetreten)');
		expect(
			describe(names, activity({ event: 'account_deleted', objectId: 'b', after: placeholder }))
				.headline
		).toBe('Konto gelöscht: Ben bleibt als Person ohne Konto');
		const claimed = describe(
			names,
			activity({
				event: 'joined',
				objectId: 'b',
				before: { ...placeholder, name: 'Benni' },
				after: { type: 'member', name: 'Ben', role: 'member', placeholder: false },
				changes: ['name']
			})
		);
		expect(claimed.headline).toBe('Benni übernommen von Ben');
		expect(claimed.changes).toEqual([]);
		// Ben took it over himself.
		expect(claimed.by).toBeNull();

		const role = describe(
			names,
			activity({
				objectId: 'b',
				before: { type: 'member', name: 'Ben', role: 'member', placeholder: false },
				after: { type: 'member', name: 'Ben', role: 'owner', placeholder: false },
				changes: ['role']
			})
		);
		expect(role.changes).toEqual([{ label: 'Rolle', before: 'Mitglied', after: 'Admin' }]);

		const renamed = describe(
			names,
			activity({
				before: { type: 'category', name: 'Fuel' },
				after: { type: 'category', name: 'Petrol' },
				changes: ['name']
			})
		);
		expect(renamed.headline).toBe('Kategorie umbenannt: „Petrol“');

		const builtIn = { type: 'category' as const, name: 'groceries', key: 'groceries' };
		const gone = describe(names, activity({ event: 'deleted', after: builtIn }));
		expect(gone.headline).toBe('Kategorie gelöscht: „Lebensmittel“');
		const restored = describe(names, activity({ event: 'created', after: builtIn }));
		expect(restored.headline).toBe('Kategorie wiederhergestellt: „Lebensmittel“');

		const settings = {
			type: 'group' as const,
			name: 'Rom',
			baseCurrency: 'EUR',
			membersCanInvite: true,
			membersCanManageMembers: true,
			membersCanEditAllEntries: true
		};
		const strict = describe(
			names,
			activity({
				before: settings,
				after: { ...settings, membersCanEditAllEntries: false },
				changes: ['membersCanEditAllEntries']
			})
		);
		expect(strict.headline).toBe('Einstellungen geändert');
		expect(strict.changes).toEqual([
			{ label: 'Alle Einträge bearbeiten', before: 'ja', after: 'nein' }
		]);
	});
});

suite('byDay and appendActivities', () => {
	it('groups lines by their local day and adds pages without doubles', () => {
		const first = activity({ id: 3, after: dinner });
		const second = activity({ id: 2, at: '2026-11-20T10:00:00Z', after: dinner });
		const lines = [first, second].map((a) => describe(names, a));
		expect(byDay(lines).map((day) => day.lines.length)).toEqual([1, 1]);

		const shown = { activities: [first], nextCursor: '3', members: [], categories: [] };
		const page = {
			activities: [first, second],
			nextCursor: null,
			members: [{ id: 'c', displayName: 'Cleo', removed: true }],
			categories: []
		};
		const merged = appendActivities(shown, page);
		expect(merged.activities.map((a) => a.id)).toEqual([3, 2]);
		expect(merged.nextCursor).toBeNull();
		expect(merged.members).toHaveLength(1);
	});
});
