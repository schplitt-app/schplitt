// A group's expenses and payments in one list, with filters (ADR 0006).

import { api, unwrap } from '#lib/api/client.js';
import type { components } from '#lib/api/schema.js';
import type { Group } from '#lib/features/groups/groups.js';

export type Entry = components['schemas']['EntryResponse'];
export type ExpenseEntry = Extract<Entry, { type: 'expense' }>;
export type PaymentEntry = Extract<Entry, { type: 'payment' }>;
export type EntryPage = components['schemas']['EntryPageResponse'];

/** The filters, as in the page's URL; empty strings mean "any". */
export interface EntryFilter {
	q: string;
	/** A category's ID, or `none` for expenses without one. */
	category: string;
	member: string;
	/** ISO dates, both included. */
	from: string;
	to: string;
}

const FILTER_KEYS = ['q', 'category', 'member', 'from', 'to'] as const;

export const NO_FILTER: EntryFilter = { q: '', category: '', member: '', from: '', to: '' };

/** Longest search text the server takes. */
export const SEARCH_MAX = 100;

export function filterFromParams(params: URLSearchParams): EntryFilter {
	const filter = { ...NO_FILTER };
	for (const key of FILTER_KEYS) {
		filter[key] = params.get(key) ?? '';
	}
	return filter;
}

/** The filters that are set, as query parameters for the URL and the API. */
export function filterToParams(filter: EntryFilter): URLSearchParams {
	const params = new URLSearchParams();
	for (const key of FILTER_KEYS) {
		const value = key === 'q' ? filter.q.trim() : filter[key];
		if (value) params.set(key, value);
	}
	return params;
}

export function isFiltered(filter: EntryFilter): boolean {
	return filterToParams(filter).size > 0;
}

/**
 * At most {@link SEARCH_MAX} characters, as the server takes; cut by code
 * points, so an emoji is never split in half.
 */
export function limitSearch(q: string | undefined): string | undefined {
	return q === undefined ? undefined : [...q].slice(0, SEARCH_MAX).join('');
}

/**
 * Adds a further page to the entries shown, leaving out any that are
 * there already: an entry moved to an earlier date between two pages
 * comes again.
 */
export function appendPage(shown: Entry[], page: Entry[]): Entry[] {
	const ids = new Set(shown.map((entry) => entry.id));
	return [...shown, ...page.filter((entry) => !ids.has(entry.id))];
}

/** A page of entries that match, newest first. */
export async function listEntries(
	groupId: string,
	filter: EntryFilter,
	cursor: string | null = null,
	fetcher: typeof fetch = fetch
): Promise<EntryPage> {
	const query = Object.fromEntries(filterToParams(filter));
	return unwrap(
		await api(fetcher).GET('/api/v1/groups/{groupId}/entries', {
			params: {
				path: { groupId },
				query: { ...query, q: limitSearch(query.q), cursor: cursor ?? undefined }
			}
		})
	);
}

/**
 * Whether the user may change or delete the entry (ADR 0004, ADR 0005):
 * owners and, if the group lets them, every member; otherwise only who
 * recorded or paid an expense, or recorded, sent or received a payment.
 */
export function canChange(entry: Entry, group: Pick<Group, 'me' | 'members' | 'permissions'>) {
	const me = group.members.find((member) => member.id === group.me);
	if (me?.role === 'owner' || group.permissions.membersCanEditAllEntries) {
		return true;
	}
	if (entry.createdBy === group.me) {
		return true;
	}
	return entry.type === 'expense'
		? paidBy(entry, group.me)
		: entry.fromMemberId === group.me || entry.toMemberId === group.me;
}

/** Whether `member` paid for the expense, alone or with others (ADR 0005). */
export function paidBy(entry: ExpenseEntry, member: string): boolean {
	return entry.payers.some((payer) => payer.memberId === member);
}

/**
 * What `member` paid for the expense and their share of it, in minor units
 * of the base currency; the difference is what the expense moves their
 * balance by.
 */
export function partOf(entry: ExpenseEntry, member: string): { paid: number; share: number } {
	return {
		paid: entry.payers.find((payer) => payer.memberId === member)?.baseAmount ?? 0,
		share: entry.shares.find((share) => share.memberId === member)?.baseAmount ?? 0
	};
}

/** Entries grouped by their date, in the order they came. */
export function byDate(entries: Entry[]): { date: string; entries: Entry[] }[] {
	const days: { date: string; entries: Entry[] }[] = [];
	for (const entry of entries) {
		const date = entry.type === 'expense' ? entry.spentOn : entry.paidOn;
		const last = days.at(-1);
		if (last?.date === date) {
			last.entries.push(entry);
		} else {
			days.push({ date, entries: [entry] });
		}
	}
	return days;
}
