// Recording, changing and deleting expenses (ADR 0005).

import { api, unwrap } from '#lib/api/client.js';
import type { components } from '#lib/api/schema.js';

export type Expense = components['schemas']['ExpenseResponse'];
export type CreateExpense = components['schemas']['CreateExpenseRequest'];

/** Titles have 1 to 200 characters, as the server checks. */
export const TITLE_MAX = 200;
export const NOTE_MAX = 2000;

export function isValidTitle(title: string): boolean {
	const length = [...title.trim().normalize('NFC')].length;
	return length >= 1 && length <= TITLE_MAX;
}

export async function createExpense(groupId: string, expense: CreateExpense): Promise<Expense> {
	return unwrap(
		await api().POST('/api/v1/groups/{groupId}/expenses', {
			params: { path: { groupId } },
			body: expense
		})
	);
}

/** Replaces the expense as a whole, based on `version`. */
export async function updateExpense(
	groupId: string,
	expenseId: string,
	version: number,
	expense: CreateExpense
): Promise<Expense> {
	return unwrap(
		await api().PUT('/api/v1/groups/{groupId}/expenses/{expenseId}', {
			params: { path: { groupId, expenseId } },
			body: { ...expense, version }
		})
	);
}

export async function deleteExpense(
	groupId: string,
	expenseId: string,
	version: number
): Promise<void> {
	unwrap(
		await api().DELETE('/api/v1/groups/{groupId}/expenses/{expenseId}', {
			params: { path: { groupId, expenseId }, query: { version } }
		})
	);
}
