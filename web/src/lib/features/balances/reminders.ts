// Payment reminders: members ask others to pay what the settlement says
// they owe, the same person at most once a day (ADR 0008).

import { api, unwrap } from '#lib/api/client.js';
import type { components } from '#lib/api/schema.js';
import type { Group } from '#lib/features/groups/groups.js';

import type { Transfer } from './balances.js';

export type Reminder = components['schemas']['ReminderResponse'];

/** How long a member waits before reminding the same person again. */
export const REMINDER_INTERVAL_MS = 24 * 60 * 60 * 1000;

/** The user's reminders in the group within the last 24 hours. */
export async function listReminders(
	groupId: string,
	fetcher: typeof fetch = fetch
): Promise<Reminder[]> {
	const result = unwrap(
		await api(fetcher).GET('/api/v1/groups/{groupId}/reminders', {
			params: { path: { groupId } }
		})
	);
	return result.reminders;
}

/** Reminds one member, or without `memberId` everyone who pays. */
export async function remindToPay(groupId: string, memberId?: string): Promise<Reminder[]> {
	const result = unwrap(
		await api().POST('/api/v1/groups/{groupId}/reminders', {
			params: { path: { groupId } },
			body: memberId ? { memberId } : {}
		})
	);
	return result.reminders;
}

/** Members with an account who are in the group now and not the user. */
function remindable(group: Pick<Group, 'members' | 'me'>, memberId: string): boolean {
	const member = group.members.find((candidate) => candidate.id === memberId);
	return !!member && !member.placeholder && !member.removed && member.id !== group.me;
}

/** Whether the user may remind the payer of this transfer: it pays them. */
export function canRemind(group: Pick<Group, 'members' | 'me'>, transfer: Transfer): boolean {
	return transfer.toMemberId === group.me && remindable(group, transfer.fromMemberId);
}

/** Everyone asking everyone would remind, each once. */
export function debtorsToRemind(
	group: Pick<Group, 'members' | 'me'>,
	transfers: Transfer[]
): string[] {
	return [
		...new Set(
			transfers.map((transfer) => transfer.fromMemberId).filter((id) => remindable(group, id))
		)
	];
}

/** When the user last reminded the member within the last 24 hours, if they did. */
export function remindedAt(reminders: Reminder[], memberId: string, now: Date): Date | null {
	const latest = reminders
		.filter((reminder) => reminder.memberId === memberId)
		.map((reminder) => new Date(reminder.sentAt))
		.filter((sent) => now.getTime() - sent.getTime() < REMINDER_INTERVAL_MS)
		.sort((a, b) => b.getTime() - a.getTime())[0];
	return latest ?? null;
}

/**
 * How long ago, for `Intl.RelativeTimeFormat` (negative): in minutes under
 * an hour (at least one), in hours after that, each rounded down.
 */
export function agoOf(sentAt: Date, now: Date): { value: number; unit: 'minute' | 'hour' } {
	const minutes = Math.max(1, Math.floor((now.getTime() - sentAt.getTime()) / 60_000));
	if (minutes < 60) return { value: -minutes, unit: 'minute' };
	return { value: -Math.floor(minutes / 60), unit: 'hour' };
}
