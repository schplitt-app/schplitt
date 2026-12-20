// A group's activity log (ADR 0006): who changed what and when, as the
// server records it, turned into lines to show.

import { api, unwrap } from '#lib/api/client.js';
import type { components } from '#lib/api/schema.js';
import { accessLabel } from '#lib/features/ai-apps/ai-access.js';
import { categoryName, type Category } from '#lib/features/categories/categories.js';
import { decimalsOf, type Currency } from '#lib/features/currencies/currencies.js';
import { shortDate } from '#lib/features/entries/dates.js';
import type { Group } from '#lib/features/groups/groups.js';
import { formatMoney } from '#lib/features/money/money.js';
import { m } from '#lib/paraglide/messages.js';

export type ActivityPage = components['schemas']['ActivityPageResponse'];
export type Activity = components['schemas']['ActivityResponse'];
type Snapshot = components['schemas']['SnapshotResponse'];
type Field = components['schemas']['ActivityFieldDto'];
type ExpenseSnapshot = Extract<Snapshot, { type: 'expense' }>;
type PaymentSnapshot = Extract<Snapshot, { type: 'payment' }>;

/** A page of the log, newest first. */
export async function listActivities(
	groupId: string,
	cursor: string | null = null,
	fetcher: typeof fetch = fetch
): Promise<ActivityPage> {
	return unwrap(
		await api(fetcher).GET('/api/v1/groups/{groupId}/activities', {
			params: { path: { groupId }, query: { cursor: cursor ?? undefined } }
		})
	);
}

/** Adds an older page, leaving out activities shown already. */
export function appendActivities(shown: ActivityPage, page: ActivityPage): ActivityPage {
	const ids = new Set(shown.activities.map((activity) => activity.id));
	const byId = <T extends { id: string }>(items: T[]) => [
		...new Map(items.map((item) => [item.id, item])).values()
	];
	return {
		activities: [
			...shown.activities,
			...page.activities.filter((activity) => !ids.has(activity.id))
		],
		nextCursor: page.nextCursor,
		members: byId([...shown.members, ...page.members]),
		categories: byId([...shown.categories, ...page.categories])
	};
}

/** What one activity says, ready to show. */
export interface ActivityLine {
	id: number;
	/** The local day, for grouping, e.g. "2026-11-21". */
	day: string;
	/** "14:03". */
	time: string;
	/** What happened, e.g. "Ausgabe geändert: „Abendessen“". */
	headline: string;
	/** For entries created or deleted: amount and payers. */
	summary: string | null;
	/** "von Anna", "von dir" or "von dir über Claude"; null if nobody acted. */
	by: string | null;
	changes: { label: string; before: string; after: string }[];
}

export interface Names {
	group: Pick<Group, 'me' | 'members' | 'baseCurrency'>;
	page: Pick<ActivityPage, 'members' | 'categories'>;
	categories: Category[];
	currencies: Currency[];
	locale: string;
}

function memberName(names: Names, id: string): string {
	const named = names.page.members.find((member) => member.id === id);
	const fromGroup = names.group.members.find((member) => member.id === id);
	const member = named
		? { name: named.displayName, removed: named.removed }
		: fromGroup
			? { name: fromGroup.displayName, removed: fromGroup.removed }
			: null;
	if (!member) return '?';
	return member.removed ? m.entry_removed_member({ name: member.name }) : member.name;
}

function categoryLabel(names: Names, id: string | null | undefined): string {
	if (id == null) return m.activity_value_none();
	const category =
		names.page.categories.find((candidate) => candidate.id === id) ??
		names.categories.find((candidate) => candidate.id === id);
	return category ? categoryName(category) : '?';
}

function money(names: Names, minor: number, currency: string): string {
	return formatMoney(minor, currency, decimalsOf(names.currencies, currency), names.locale);
}

function quoted(text: string): string {
	return m.activity_quoted({ text });
}

function payers(names: Names, expense: ExpenseSnapshot): string {
	if (expense.payers.length === 1) return memberName(names, expense.payers[0].memberId);
	return expense.payers
		.map(
			(payer) =>
				`${memberName(names, payer.memberId)} ${money(names, payer.amount, expense.currency)}`
		)
		.join(', ');
}

const METHODS = {
	equal: m.split_equal,
	shares: m.split_shares,
	percent: m.split_percent,
	exact: m.split_exact
} as const;

/** "Anna, Ben · Gleich" or "Anna 2, Ben 1 · Anteile". */
function shares(names: Names, expense: ExpenseSnapshot): string {
	const value = (share: ExpenseSnapshot['shares'][number]) => {
		if (share.value == null) return '';
		switch (expense.splitMethod) {
			case 'percent':
				return ` ${new Intl.NumberFormat(names.locale, { maximumFractionDigits: 2 }).format(share.value / 100)} %`;
			case 'exact':
				return ` ${money(names, share.value, expense.currency)}`;
			default:
				return ` ${share.value}`;
		}
	};
	const people = expense.shares
		.map((share) => `${memberName(names, share.memberId)}${value(share)}`)
		.join(', ');
	return `${people} · ${METHODS[expense.splitMethod]()}`;
}

function amount(names: Names, entry: ExpenseSnapshot | PaymentSnapshot): string {
	const original = money(names, entry.amount, entry.currency);
	if (entry.currency === names.group.baseCurrency) return original;
	return m.activity_amount_converted({
		amount: original,
		base: money(names, entry.baseAmount, names.group.baseCurrency)
	});
}

function note(text: string | null | undefined): string {
	return text ? quoted(text) : m.activity_value_none();
}

function yesNo(value: boolean): string {
	return value ? m.activity_yes() : m.activity_no();
}

const LABELS: Record<Field, () => string> = {
	name: m.activity_field_name,
	baseCurrency: m.activity_field_base_currency,
	membersCanInvite: m.permission_invite,
	membersCanManageMembers: m.permission_manage_members,
	membersCanEditAllEntries: m.permission_edit_all,
	aiAccess: m.settings_ai_access,
	role: m.activity_field_role,
	title: m.activity_field_title,
	category: m.activity_field_category,
	date: m.activity_field_date,
	amount: m.activity_field_amount,
	payers: m.activity_field_payers,
	shares: m.activity_field_shares,
	note: m.note,
	from: m.activity_field_from,
	to: m.activity_field_to
};

/** A field's value in a snapshot, as text. */
function value(names: Names, snapshot: Snapshot, field: Field): string {
	switch (snapshot.type) {
		case 'group':
			switch (field) {
				case 'name':
					return quoted(snapshot.name);
				case 'baseCurrency':
					return snapshot.baseCurrency;
				case 'membersCanInvite':
					return yesNo(snapshot.membersCanInvite);
				case 'membersCanManageMembers':
					return yesNo(snapshot.membersCanManageMembers);
				case 'membersCanEditAllEntries':
					return yesNo(snapshot.membersCanEditAllEntries);
				case 'aiAccess':
					return accessLabel(snapshot.aiAccess ?? 'add');
			}
			break;
		case 'member':
			if (field === 'name') return snapshot.name;
			if (field === 'role')
				return snapshot.role === 'owner' ? m.member_owner() : m.activity_role_member();
			break;
		case 'category':
			if (field === 'name') return quoted(snapshot.name);
			break;
		case 'expense':
			switch (field) {
				case 'title':
					return quoted(snapshot.title);
				case 'category':
					return categoryLabel(names, snapshot.categoryId);
				case 'date':
					return shortDate(snapshot.spentOn, names.locale);
				case 'amount':
					return amount(names, snapshot);
				case 'payers':
					return payers(names, snapshot);
				case 'shares':
					return shares(names, snapshot);
				case 'note':
					return note(snapshot.note);
			}
			break;
		case 'payment':
			switch (field) {
				case 'from':
					return memberName(names, snapshot.fromMemberId);
				case 'to':
					return memberName(names, snapshot.toMemberId);
				case 'amount':
					return amount(names, snapshot);
				case 'date':
					return shortDate(snapshot.paidOn, names.locale);
				case 'note':
					return note(snapshot.note);
			}
			break;
	}
	return '';
}

function headline(names: Names, activity: Activity): string {
	const { after, before, event } = activity;
	switch (after.type) {
		case 'group':
			return event === 'created' ? m.activity_group_created() : m.activity_group_changed();
		case 'member': {
			const name = memberName(names, activity.objectId);
			switch (event) {
				case 'added':
					return m.activity_member_added({ name });
				case 'joined':
					return before?.type === 'member' && before.placeholder && !after.placeholder
						? m.activity_member_claimed({ placeholder: before.name, name })
						: m.activity_member_joined({ name });
				case 'left':
					return m.activity_member_left({ name });
				case 'removed':
					return m.activity_member_removed({ name });
				case 'account_deleted':
					return m.activity_member_account_deleted({ name });
				default:
					return m.activity_member_changed({ name });
			}
		}
		case 'category': {
			const name = quoted(categoryName(after));
			// A built-in one is there from the start; it only comes back.
			if (event === 'created' && after.key != null) return m.activity_category_restored({ name });
			if (event === 'created') return m.activity_category_created({ name });
			if (event === 'deleted') return m.activity_category_deleted({ name });
			return m.activity_category_changed({ name });
		}
		case 'expense': {
			const title = quoted(after.title);
			if (event === 'created') return m.activity_expense_created({ title });
			if (event === 'deleted') return m.activity_expense_deleted({ title });
			return m.activity_expense_changed({ title });
		}
		case 'payment': {
			const from = memberName(names, after.fromMemberId);
			const to = memberName(names, after.toMemberId);
			if (event === 'created') return m.activity_payment_created({ from, to });
			if (event === 'deleted') return m.activity_payment_deleted({ from, to });
			return m.activity_payment_changed({ from, to });
		}
	}
}

function summary(names: Names, activity: Activity): string | null {
	if (activity.event !== 'created' && activity.event !== 'deleted') return null;
	const { after } = activity;
	if (after.type === 'expense') {
		return m.activity_expense_summary({
			amount: amount(names, after),
			payers: payers(names, after)
		});
	}
	if (after.type === 'payment') return amount(names, after);
	return null;
}

/** The local day of a moment, as ISO text. */
function localDay(at: Date): string {
	const month = String(at.getMonth() + 1).padStart(2, '0');
	const day = String(at.getDate()).padStart(2, '0');
	return `${at.getFullYear()}-${month}-${day}`;
}

/** Who acted, and the AI app or key they acted through. */
function byline(names: Names, activity: Activity): string | null {
	// Joining or leaving on their own says who already.
	if (activity.actorId == null || activity.actorId === activity.objectId) return null;
	const by =
		activity.actorId === names.group.me
			? m.activity_by_you()
			: m.activity_by({ name: memberName(names, activity.actorId) });
	const agent = activity.agent;
	if (!agent) return by;
	return m.activity_via({
		by,
		agent: agent.kind === 'app' && agent.name ? agent.name : m.activity_via_key()
	});
}

export function describe(names: Names, activity: Activity): ActivityLine {
	const at = new Date(activity.at);
	const before = activity.before;
	return {
		id: activity.id,
		day: localDay(at),
		time: new Intl.DateTimeFormat(names.locale, { timeStyle: 'short' }).format(at),
		headline: headline(names, activity),
		summary: summary(names, activity),
		by: byline(names, activity),
		changes: before
			? activity.changes
					// Taking over a placeholder already names both in the headline.
					.filter((field) => !(activity.event === 'joined' && field === 'name'))
					.map((field) => ({
						label: LABELS[field](),
						before: value(names, before, field),
						after: value(names, activity.after, field)
					}))
			: []
	};
}

/** Lines grouped by their local day, in the order they came. */
export function byDay(lines: ActivityLine[]): { day: string; lines: ActivityLine[] }[] {
	const days: { day: string; lines: ActivityLine[] }[] = [];
	for (const line of lines) {
		const last = days.at(-1);
		if (last?.day === line.day) {
			last.lines.push(line);
		} else {
			days.push({ day: line.day, lines: [line] });
		}
	}
	return days;
}
