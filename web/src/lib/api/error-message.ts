// Turns what an API call threw into a sentence for the user.

import { error } from '@sveltejs/kit';

import { m } from '#lib/paraglide/messages.js';

import { ApiError } from './client.js';

/** A translated message for an error from the API or the network. */
export function errorMessage(error: unknown): string {
	if (error instanceof ApiError) {
		switch (error.code) {
			case 'exchange_rate_required':
				return m.error_exchange_rate_required();
			case 'last_owner':
				return m.error_last_owner();
			case 'base_currency_locked':
				return m.error_base_currency_locked();
			case 'invalid_invite':
				return m.invite_invalid();
			case 'already_member':
				return m.invite_already_member();
			case 'not_a_receipt':
				return m.error_not_a_receipt();
			case 'receipt_too_large':
				return m.error_receipt_too_large();
			case 'too_many_receipts':
				return m.error_too_many_receipts();
			case 'too_many_uploads':
				return m.error_too_many_uploads();
			case 'name_taken':
				return m.category_name_taken();
			case 'reminded_recently':
				return m.error_reminded_recently();
			case 'nothing_owed':
				return m.error_nothing_owed();
			case 'not_remindable':
				return m.error_not_remindable();
			case 'group_full':
				return m.error_group_full();
			case 'too_many_groups':
				return m.error_too_many_groups();
			case 'too_many_invites':
				return m.error_too_many_invites();
			case 'too_many_ai_clients':
				return m.error_too_many_ai_clients();
			case 'account_pending':
				return m.error_account_pending();
			case 'account_in_groups':
				return m.error_account_in_groups();
			case 'invalid_paypal_me':
				return m.payee_paypal_invalid();
			case 'invalid_iban':
				return m.payee_iban_invalid();
			case 'invalid_account_holder':
				return m.payee_holder_invalid();
			case 'holder_without_iban':
				return m.payee_holder_without_iban();
			case 'invalid_wero':
				return m.payee_wero_invalid();
		}
		switch (error.status) {
			case 401:
				return m.error_signed_out();
			case 403:
				return m.error_forbidden();
			case 404:
				return m.error_not_found();
			case 409:
				return m.error_conflict();
			case 422:
				return m.error_invalid();
			case 429:
				return m.error_rate_limited();
			default:
				return m.error_server();
		}
	}
	// fetch throws a TypeError when the request did not reach the server.
	if (error instanceof TypeError) {
		return m.server_unreachable();
	}
	return m.error_server();
}

/** Ends a load function with the error page, keeping the server's status. */
export function failLoad(cause: unknown): never {
	const status = cause instanceof ApiError ? cause.status : 503;
	error(status, errorMessage(cause));
}
