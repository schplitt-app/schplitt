// Who owes whom in a group, and the transfers that settle it (ADR 0005).

import { api, unwrap } from '#lib/api/client.js';
import type { components } from '#lib/api/schema.js';
import type { Group } from '#lib/features/groups/groups.js';
import { currentMembers } from '#lib/features/groups/groups.js';

export type Balances = components['schemas']['BalancesResponse'];
export type Transfer = components['schemas']['TransferResponse'];

export async function getBalances(
	groupId: string,
	fetcher: typeof fetch = fetch
): Promise<Balances> {
	return unwrap(
		await api(fetcher).GET('/api/v1/groups/{groupId}/balances', { params: { path: { groupId } } })
	);
}

/** The member's balance in minor units: positive gets money, negative owes. */
export function balanceOf(balances: Pick<Balances, 'balances'>, memberId: string): number {
	return balances.balances.find((balance) => balance.memberId === memberId)?.amount ?? 0;
}

export interface MemberBalance {
	memberId: string;
	amount: number;
}

/**
 * Every current member with their balance, zero included, and removed
 * members who still have one; those who get the most first, then by the
 * order of {@link currentMembers}.
 */
export function balanceRows(
	group: Pick<Group, 'members' | 'me'>,
	balances: Pick<Balances, 'balances'>,
	locale: string
): MemberBalance[] {
	const current = currentMembers(group, locale).map((member) => member.id);
	const removed = balances.balances
		.map((balance) => balance.memberId)
		.filter((id) => !current.includes(id));
	return [...current, ...removed]
		.map((memberId, order) => ({ memberId, amount: balanceOf(balances, memberId), order }))
		.sort((a, b) => b.amount - a.amount || a.order - b.order)
		.map(({ memberId, amount }) => ({ memberId, amount }));
}

/** The transfers the user takes part in first, the others after them. */
export function sortTransfers(transfers: Transfer[], me: string): Transfer[] {
	const mine = (transfer: Transfer) => transfer.fromMemberId === me || transfer.toMemberId === me;
	return [...transfers.filter(mine), ...transfers.filter((transfer) => !mine(transfer))];
}
