// A group's expenses and payments as CSV, and the figures of its printable
// report (ADR 0006). Built in the browser from what the API sends.

import { api, unwrap } from '#lib/api/client.js';
import { getBalances, type Balances } from '#lib/features/balances/balances.js';
import { categoryName, type Category } from '#lib/features/categories/categories.js';
import { decimalsOf, type Currency } from '#lib/features/currencies/currencies.js';
import type { Entry } from '#lib/features/entries/entries.js';
import {
	currentMembers,
	memberName,
	type Group,
	type Member
} from '#lib/features/groups/groups.js';
import { amountInput, decimalSeparator, rateInput } from '#lib/features/money/money.js';
import { m } from '#lib/paraglide/messages.js';

/** Entries per request; the most the server sends at once. */
const PAGE_SIZE = 200;

/** Loads tried before the export takes what it has. */
const ATTEMPTS = 3;

/**
 * Every expense and payment of the group, newest first, matching the
 * server's balances. Pages come one after another; an entry another
 * member moves meanwhile to a page already loaded would be missing, so
 * the sums are checked against the balances and, if they differ, it all
 * loads again. While members keep changing entries, the last try counts.
 */
export async function listAllEntries(
	groupId: string,
	fetcher: typeof fetch = fetch
): Promise<Entry[]> {
	return untilAddsUp(
		() => listEntryPages(groupId, fetcher),
		() => getBalances(groupId, fetcher)
	);
}

/** Loads the entries until they match the balances, at most three times. */
export async function untilAddsUp(
	load: () => Promise<Entry[]>,
	balances: () => Promise<Pick<Balances, 'balances'>>
): Promise<Entry[]> {
	let entries: Entry[] = [];
	for (let attempt = 0; attempt < ATTEMPTS; attempt++) {
		entries = await load();
		if (addsUp(entries, await balances())) break;
	}
	return entries;
}

/** Whether the entries give every member the balance the server has. */
export function addsUp(entries: Entry[], balances: Pick<Balances, 'balances'>): boolean {
	const sums = new Map<string, number>();
	for (const entry of entries) {
		const members =
			entry.type === 'payment'
				? [entry.fromMemberId, entry.toMemberId]
				: [...entry.payers, ...entry.shares].map((part) => part.memberId);
		for (const member of new Set(members)) {
			sums.set(member, (sums.get(member) ?? 0) + balanceChange(entry, member));
		}
	}
	const expected = new Map(balances.balances.map((balance) => [balance.memberId, balance.amount]));
	for (const member of new Set([...sums.keys(), ...expected.keys()])) {
		if ((sums.get(member) ?? 0) !== (expected.get(member) ?? 0)) return false;
	}
	return true;
}

/** Every expense and payment of the group, page by page; newest first. */
async function listEntryPages(groupId: string, fetcher: typeof fetch): Promise<Entry[]> {
	const entries: Entry[] = [];
	const seen = new Set<string>();
	let cursor: string | undefined;
	do {
		const page = unwrap(
			await api(fetcher).GET('/api/v1/groups/{groupId}/entries', {
				params: { path: { groupId }, query: { limit: PAGE_SIZE, cursor } }
			})
		);
		// An entry moved to another date between two pages may come twice.
		for (const entry of page.entries) {
			if (!seen.has(entry.id)) {
				seen.add(entry.id);
				entries.push(entry);
			}
		}
		cursor = page.nextCursor ?? undefined;
	} while (cursor);
	return entries;
}

export function entryDate(entry: Entry): string {
	return entry.type === 'expense' ? entry.spentOn : entry.paidOn;
}

/** Oldest first: by date, then by ID, the server's order the other way round. */
export function oldestFirst(entries: Entry[]): Entry[] {
	return entries.toSorted((a, b) => {
		const byDate = entryDate(a).localeCompare(entryDate(b));
		if (byDate !== 0) return byDate;
		return a.id < b.id ? -1 : a.id > b.id ? 1 : 0;
	});
}

/**
 * The members that get a column: current ones as in the balances, then
 * removed ones by name. The group lists removed members only while an
 * entry still names them.
 */
export function exportMembers(group: Pick<Group, 'members' | 'me'>, locale: string): Member[] {
	const collator = new Intl.Collator(locale, { sensitivity: 'base' });
	const removed = group.members
		.filter((member) => member.removed)
		.toSorted((a, b) => collator.compare(a.displayName, b.displayName));
	return [...currentMembers(group, locale), ...removed];
}

/**
 * What the entry moves the member's balance by, in minor units of the base
 * currency: an expense credits what they paid and debits their share, a
 * payment credits who sent it and debits who received it.
 */
export function balanceChange(entry: Entry, memberId: string): number {
	if (entry.type === 'payment') {
		if (entry.fromMemberId === memberId) return entry.baseAmount;
		if (entry.toMemberId === memberId) return -entry.baseAmount;
		return 0;
	}
	const paid = entry.payers.find((payer) => payer.memberId === memberId)?.baseAmount ?? 0;
	const share = entry.shares.find((share) => share.memberId === memberId)?.baseAmount ?? 0;
	return paid - share;
}

/** The expense's title, or who paid whom. */
export function entryDescription(entry: Entry, group: Pick<Group, 'members'>): string {
	if (entry.type === 'expense') return entry.title;
	return m.entry_payment_from_to({
		from: memberName(group, entry.fromMemberId),
		to: memberName(group, entry.toMemberId)
	});
}

/** Everyone who paid, by name. */
export function payerNames(entry: Entry, group: Pick<Group, 'members'>): string {
	if (entry.type === 'payment') return memberName(group, entry.fromMemberId);
	return entry.payers.map((payer) => memberName(group, payer.memberId)).join(', ');
}

export function entryCategory(entry: Entry, categories: Category[]): string {
	if (entry.type !== 'expense' || entry.categoryId == null) return '';
	const category = categories.find((candidate) => candidate.id === entry.categoryId);
	return category ? categoryName(category) : '';
}

export interface ExportSource {
	group: Pick<Group, 'name' | 'baseCurrency' | 'members' | 'me'>;
	categories: Category[];
	currencies: Currency[];
	/** In any order. */
	entries: Entry[];
	locale: string;
}

/** A text cell; a number cell is written as it is. */
type Cell = { text: string } | { number: string };

/**
 * The CSV file's text: a header, one row per entry oldest first and a row
 * with each member's total, which is their balance. German uses `;` and a
 * decimal comma, English `,` and a decimal point, so a spreadsheet in that
 * language opens it as it is. Starts with a byte order mark; rows end in
 * CRLF (RFC 4180).
 */
export function toCsv(source: ExportSource): string {
	const { group, categories, currencies, locale } = source;
	const separator = decimalSeparator(locale) === ',' ? ';' : ',';
	const members = exportMembers(group, locale);
	const baseDecimals = decimalsOf(currencies, group.baseCurrency);
	const text = (value: string): Cell => ({ text: value });
	const money = (minor: number, decimals: number): Cell => ({
		number: amountInput(minor, decimals, locale)
	});

	const header = [
		m.export_column_date(),
		m.export_column_type(),
		m.export_column_description(),
		m.export_column_category(),
		m.export_column_paid_by(),
		m.export_column_amount(),
		m.export_column_currency(),
		m.export_column_rate(),
		m.export_column_base_amount({ currency: group.baseCurrency }),
		...members.map((member) => memberName(group, member.id)),
		m.export_column_note()
	].map(text);

	const totals = members.map(() => 0);
	const rows = oldestFirst(source.entries).map((entry) => {
		const changes = members.map((member) => balanceChange(entry, member.id));
		changes.forEach((change, index) => (totals[index] += change));
		return [
			text(entryDate(entry)),
			text(entry.type === 'expense' ? m.export_type_expense() : m.entry_payment()),
			text(entryDescription(entry, group)),
			text(entryCategory(entry, categories)),
			text(payerNames(entry, group)),
			money(entry.amount, decimalsOf(currencies, entry.currency)),
			text(entry.currency),
			entry.exchangeRate ? { number: rateInput(entry.exchangeRate, locale) } : text(''),
			money(entry.baseAmount, baseDecimals),
			...changes.map((change) => money(change, baseDecimals)),
			text(entry.note ?? '')
		];
	});

	const footer = [
		text(m.export_row_balance()),
		...Array.from({ length: 8 }, () => text('')),
		...totals.map((total) => money(total, baseDecimals)),
		text('')
	];

	const lines = [header, ...rows, footer].map((row) => row.map(csvCell).join(separator));
	return '\uFEFF' + lines.map((line) => line + '\r\n').join('');
}

/** Characters that make a spreadsheet read a cell as a formula. */
const FORMULA_START = /^[=+\-@\t\r]/;

/**
 * The cell for the file: text that a spreadsheet would run as a formula
 * gets a leading `'` (CSV injection); quoted if it holds a comma, a
 * semicolon, a quote or a line break. Number cells never hold the
 * separator: German ones use `,` between `;`, English ones `.` between `,`.
 */
export function csvCell(cell: Cell): string {
	let value = 'text' in cell ? cell.text : cell.number;
	if ('text' in cell && FORMULA_START.test(value)) value = `'${value}`;
	// Both separators, so a spreadsheet set to the other one cannot split
	// the cell and start a new one with a formula.
	if ('text' in cell && /[,;"\r\n]/.test(value)) {
		return `"${value.replaceAll('"', '""')}"`;
	}
	return value;
}

/**
 * A file name from the group's name and the day, e.g.
 * "Urlaub-Rom-2026-11-21.csv": letters, marks and digits of any script
 * stay, everything else becomes a hyphen; at most 60 characters.
 */
export function exportFileName(groupName: string, day: string, extension: string): string {
	const name = [
		...groupName
			.normalize('NFC')
			.replace(/[^\p{L}\p{M}\p{N}]+/gu, '-')
			.replace(/^-+/, '')
	]
		// By code points, so no character is cut in half.
		.slice(0, 60)
		.join('')
		.replace(/-+$/, '');
	return `${name || 'schplitt'}-${day}.${extension}`;
}

/** Offers the text as a file to save. */
export function download(content: string, fileName: string, type: string): void {
	const url = URL.createObjectURL(new Blob([content], { type }));
	const link = document.createElement('a');
	link.href = url;
	link.download = fileName;
	// Some browsers only download from links in the page.
	document.body.append(link);
	link.click();
	link.remove();
	// Some browsers start the download after the click returns.
	setTimeout(() => URL.revokeObjectURL(url), 10_000);
}

/** First and last day with an entry; null without entries. */
export function period(entries: Entry[]): { from: string; to: string } | null {
	if (entries.length === 0) return null;
	const days = entries.map(entryDate).toSorted();
	return { from: days[0], to: days.at(-1)! };
}

/** Sum of the expenses in the base currency; payments only move money. */
export function totalSpent(entries: Entry[]): number {
	return entries.reduce(
		(sum, entry) => (entry.type === 'expense' ? sum + entry.baseAmount : sum),
		0
	);
}
