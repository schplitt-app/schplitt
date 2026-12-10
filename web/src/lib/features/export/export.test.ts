import { afterEach, describe, expect, it } from 'vitest';

import type { Category } from '#lib/features/categories/categories.js';
import type { Entry } from '#lib/features/entries/entries.js';
import type { Member } from '#lib/features/groups/groups.js';
import { getLocale, overwriteGetLocale } from '#lib/paraglide/runtime.js';

import {
	addsUp,
	balanceChange,
	csvCell,
	exportFileName,
	exportMembers,
	untilAddsUp,
	oldestFirst,
	period,
	toCsv,
	totalSpent
} from './export';

function member(id: string, displayName: string, removed = false): Member {
	return { id, displayName, role: 'member', placeholder: false, removed, version: 1 };
}

// The same group as the app's export test (ADR 0006): keep both in step.
const group = {
	name: 'Urlaub Rom',
	baseCurrency: 'EUR',
	me: 'a',
	members: [member('a', 'Anna'), member('b', 'Ben'), member('c', 'Cleo, die Große', true)]
};

const categories: Category[] = [
	{ id: 'k1', key: 'restaurants', name: null, version: 1 } as Category
];

const currencies = [
	{ code: 'EUR', minorUnits: 2 },
	{ code: 'CHF', minorUnits: 2 }
];

const dinner: Entry = {
	type: 'expense',
	id: 'e1',
	title: 'Abendessen',
	categoryId: 'k1',
	spentOn: '2026-07-02',
	amount: 9000,
	currency: 'EUR',
	baseAmount: 9000,
	payers: [
		{ memberId: 'a', amount: 6000, baseAmount: 6000 },
		{ memberId: 'b', amount: 3000, baseAmount: 3000 }
	],
	splitMethod: 'equal',
	shares: [
		{ memberId: 'a', amount: 3000, baseAmount: 3000 },
		{ memberId: 'b', amount: 3000, baseAmount: 3000 },
		{ memberId: 'c', amount: 3000, baseAmount: 3000 }
	],
	note: 'mit "Dessert"',
	version: 1,
	receiptCount: 0
};

const train: Entry = {
	type: 'expense',
	id: 'e2',
	title: '=HYPERLINK("x")',
	categoryId: null,
	spentOn: '2026-07-01',
	amount: 2000,
	currency: 'CHF',
	exchangeRate: '1.05',
	baseAmount: 2100,
	payers: [{ memberId: 'c', amount: 2000, baseAmount: 2100 }],
	splitMethod: 'equal',
	shares: [
		{ memberId: 'a', amount: 1000, baseAmount: 1050 },
		{ memberId: 'c', amount: 1000, baseAmount: 1050 }
	],
	note: null,
	version: 1,
	receiptCount: 0
};

const payment: Entry = {
	type: 'payment',
	id: 'p1',
	fromMemberId: 'b',
	toMemberId: 'a',
	amount: 1500,
	currency: 'EUR',
	baseAmount: 1500,
	paidOn: '2026-07-03',
	note: null,
	version: 1
};

// Newest first, as the server sends them.
const entries = [payment, dinner, train];

describe('balanceChange', () => {
	it('credits what a member paid and debits their share', () => {
		expect(balanceChange(dinner, 'a')).toBe(3000);
		expect(balanceChange(dinner, 'b')).toBe(0);
		expect(balanceChange(dinner, 'c')).toBe(-3000);
	});

	it('credits who sent a payment and debits who received it', () => {
		expect(balanceChange(payment, 'b')).toBe(1500);
		expect(balanceChange(payment, 'a')).toBe(-1500);
		expect(balanceChange(payment, 'c')).toBe(0);
	});
});

describe('exportMembers', () => {
	it('lists the user first, then the others by name, removed members last', () => {
		const members = exportMembers(group, 'de').map((m) => m.id);
		expect(members).toEqual(['a', 'b', 'c']);
	});
});

describe('oldestFirst', () => {
	it('sorts by date, then by ID', () => {
		const sameDay = { ...payment, id: 'p0', paidOn: '2026-07-02' };
		expect(oldestFirst([...entries, sameDay]).map((entry) => entry.id)).toEqual([
			'e2',
			'e1',
			'p0',
			'p1'
		]);
	});
});

describe('toCsv', () => {
	const interfaceLocale = getLocale;
	afterEach(() => overwriteGetLocale(interfaceLocale));

	it('writes German with semicolons and decimal commas', () => {
		const csv = toCsv({ group, categories, currencies, entries, locale: 'de' });
		expect(csv.split('\r\n')).toEqual([
			'\uFEFFDatum;Art;Beschreibung;Kategorie;Bezahlt von;Betrag;Währung;Kurs;Betrag in EUR;Anna;Ben;"Cleo, die Große (ausgetreten)";Notiz',
			`2026-07-01;Ausgabe;"'=HYPERLINK(""x"")";;"Cleo, die Große (ausgetreten)";20,00;CHF;1,05;21,00;-10,50;0,00;10,50;`,
			'2026-07-02;Ausgabe;Abendessen;Restaurant & Café;"Anna, Ben";90,00;EUR;;90,00;30,00;0,00;-30,00;"mit ""Dessert"""',
			'2026-07-03;Zahlung;Ben an Anna;;Ben;15,00;EUR;;15,00;-15,00;15,00;0,00;',
			'Saldo;;;;;;;;;4,50;15,00;-19,50;',
			''
		]);
	});

	it('writes English with commas and decimal points', () => {
		// The texts follow the language of the interface, as `locale` does.
		overwriteGetLocale(() => 'en');
		const csv = toCsv({ group, categories, currencies, entries, locale: 'en' });
		const lines = csv.split('\r\n');
		expect(lines[0]).toBe(
			'\uFEFFDate,Type,Description,Category,Paid by,Amount,Currency,Rate,Amount in EUR,Anna,Ben,"Cleo, die Große (left)",Note'
		);
		expect(lines[4]).toBe('Balance,,,,,,,,,4.50,15.00,-19.50,');
	});

	it('has a header and a balance row without entries', () => {
		const csv = toCsv({ group, categories, currencies, entries: [], locale: 'de' });
		expect(csv.split('\r\n')).toHaveLength(3);
	});
});

describe('csvCell', () => {
	it('defuses text that a spreadsheet would run as a formula', () => {
		for (const start of ['=', '+', '-', '@', '\t', '\r']) {
			expect(csvCell({ text: `${start}1` })).toMatch(/^"?'/);
		}
		expect(csvCell({ text: 'a=1' })).toBe('a=1');
	});

	it('leaves negative numbers alone', () => {
		expect(csvCell({ number: '-12,50' })).toBe('-12,50');
		expect(csvCell({ number: '-12.50' })).toBe('-12.50');
	});

	it('quotes both separators, quotes and line breaks', () => {
		expect(csvCell({ text: 'a;b' })).toBe('"a;b"');
		// A spreadsheet set to `,` must not start a cell with the formula.
		expect(csvCell({ text: 'x,=1+1' })).toBe('"x,=1+1"');
		expect(csvCell({ text: 'say "hi"' })).toBe('"say ""hi"""');
		expect(csvCell({ text: 'two\nlines' })).toBe('"two\nlines"');
	});
});

describe('exportFileName', () => {
	it('keeps letters and digits of any script', () => {
		expect(exportFileName('Urlaub: Rom/Neapel 2026!', '2026-11-21', 'csv')).toBe(
			'Urlaub-Rom-Neapel-2026-2026-11-21.csv'
		);
		expect(exportFileName('Ferien Zürich ☀', '2026-11-21', 'csv')).toBe(
			'Ferien-Zürich-2026-11-21.csv'
		);
		expect(exportFileName('../..', '2026-11-21', 'csv')).toBe('schplitt-2026-11-21.csv');
		expect(exportFileName('हिन्दी', '2026-11-21', 'csv')).toBe('हिन्दी-2026-11-21.csv');
	});

	it('cuts long names by characters, without a hyphen at the end', () => {
		expect(exportFileName(`${'a'.repeat(59)} Trip`, '2026-11-21', 'csv')).toBe(
			`${'a'.repeat(59)}-2026-11-21.csv`
		);
		// U+20000 is a letter outside the BMP: two UTF-16 units.
		expect(exportFileName(`${'a'.repeat(59)}\u{20000}\u{20000}`, '2026-11-21', 'csv')).toBe(
			`${'a'.repeat(59)}\u{20000}-2026-11-21.csv`
		);
	});
});

describe('period and totalSpent', () => {
	it('spans the first to the last day and sums only expenses', () => {
		expect(period(entries)).toEqual({ from: '2026-07-01', to: '2026-07-03' });
		expect(period([])).toBeNull();
		expect(totalSpent(entries)).toBe(11100);
	});
});

describe('addsUp', () => {
	const balances = {
		balances: [
			{ memberId: 'a', amount: 450 },
			{ memberId: 'b', amount: 1500 },
			{ memberId: 'c', amount: -1950 }
		]
	};

	it('tells whether the entries give the balances the server has', () => {
		expect(addsUp(entries, balances)).toBe(true);
		expect(addsUp([payment, dinner], balances)).toBe(false);
		expect(addsUp([], { balances: [] })).toBe(true);
	});
});

describe('untilAddsUp', () => {
	const balances = async () => ({
		balances: [
			{ memberId: 'a', amount: 450 },
			{ memberId: 'b', amount: 1500 },
			{ memberId: 'c', amount: -1950 }
		]
	});

	/** Answers each load with the next list, the last one from then on. */
	function loads(answers: Entry[][]) {
		let count = 0;
		const load = async () => answers[Math.min(count++, answers.length - 1)];
		return { load, count: () => count };
	}

	it('loads again when the sums do not match the balances', async () => {
		const server = loads([[payment, dinner], entries]);
		expect(await untilAddsUp(server.load, balances)).toEqual(entries);
		expect(server.count()).toBe(2);
	});

	it('takes the last load after three that do not match', async () => {
		const server = loads([[payment]]);
		expect(await untilAddsUp(server.load, balances)).toEqual([payment]);
		expect(server.count()).toBe(3);
	});
});
