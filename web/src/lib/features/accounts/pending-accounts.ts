// Accounts waiting for an admin's approval (ADR 0004).

import { api, unwrap } from '#lib/api/client.js';
import type { components } from '#lib/api/schema.js';

export type PendingAccount = components['schemas']['PendingAccountResponse'];

/** The accounts waiting, oldest first; only admins may ask. */
export async function listPendingAccounts(
	fetcher: typeof fetch = fetch
): Promise<PendingAccount[]> {
	return unwrap(await api(fetcher).GET('/api/v1/admin/accounts/pending'));
}

/** Lets the user in; the server mails them. */
export async function approveAccount(userId: string): Promise<void> {
	unwrap(
		await api().POST('/api/v1/admin/accounts/{userId}/approve', {
			params: { path: { userId } }
		})
	);
}

/** Declines and deletes the account; the server mails the user. */
export async function rejectAccount(userId: string): Promise<void> {
	unwrap(
		await api().POST('/api/v1/admin/accounts/{userId}/reject', {
			params: { path: { userId } }
		})
	);
}
