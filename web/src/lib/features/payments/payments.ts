// Recording, changing and deleting payments between members (ADR 0005).

import { api, unwrap } from '#lib/api/client.js';
import type { components } from '#lib/api/schema.js';

export type Payment = components['schemas']['PaymentResponse'];
export type CreatePayment = components['schemas']['CreatePaymentRequest'];

export async function createPayment(groupId: string, payment: CreatePayment): Promise<Payment> {
	return unwrap(
		await api().POST('/api/v1/groups/{groupId}/payments', {
			params: { path: { groupId } },
			body: payment
		})
	);
}

/** Replaces the payment as a whole, based on `version`. */
export async function updatePayment(
	groupId: string,
	paymentId: string,
	version: number,
	payment: CreatePayment
): Promise<Payment> {
	return unwrap(
		await api().PUT('/api/v1/groups/{groupId}/payments/{paymentId}', {
			params: { path: { groupId, paymentId } },
			body: { ...payment, version }
		})
	);
}

export async function deletePayment(
	groupId: string,
	paymentId: string,
	version: number
): Promise<void> {
	unwrap(
		await api().DELETE('/api/v1/groups/{groupId}/payments/{paymentId}', {
			params: { path: { groupId, paymentId }, query: { version } }
		})
	);
}
