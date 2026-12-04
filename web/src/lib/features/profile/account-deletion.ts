// Deleting the signed-in user's account (ADR 0004).

import { api, unwrap } from '#lib/api/client.js';
import type { components } from '#lib/api/schema.js';

/** What deleting the account would do. */
export type AccountDeletion = components['schemas']['AccountDeletionResponse'];

/** The word the user types to confirm; compared without regard to case. */
export function confirmsDeletion(typed: string, word: string): boolean {
	return typed.trim().toLocaleLowerCase() === word.toLocaleLowerCase();
}

/** Which groups are deleted, and which stand in the way. */
export async function fetchAccountDeletion(): Promise<AccountDeletion> {
	return unwrap(await api().GET('/api/v1/me/deletion'));
}

/**
 * Deletes the account for good; the session ends with it. Throws an
 * ApiError with `sole_owner` if a group still needs another admin.
 */
export async function deleteAccount(): Promise<components['schemas']['DeletedAccountResponse']> {
	return unwrap(await api().DELETE('/api/v1/me'));
}
