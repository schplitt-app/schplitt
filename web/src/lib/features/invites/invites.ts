// Invite links (ADR 0004). The token travels only in the link's fragment
// and in request bodies, never in a URL sent to a server.

import { api, unwrap } from '#lib/api/client.js';
import type { components } from '#lib/api/schema.js';

export type Invite = components['schemas']['InviteResponse'];
export type CreatedInvite = components['schemas']['CreatedInviteResponse'];
export type InvitePreview = components['schemas']['InvitePreviewResponse'];
export type AcceptedInvite = components['schemas']['AcceptInviteResponse'];

/** Lifetimes to choose from, in hours; the server's default is a week. */
export const LIFETIMES = [1, 24, 168, 720] as const;
export const DEFAULT_LIFETIME = 168;

/** Limits to choose from; `null` lets the link be used any number of times. */
export const USE_LIMITS = [null, 1, 2, 5, 10, 20] as const;

/** The group's invites that still work, oldest first. */
export async function listInvites(
	groupId: string,
	fetcher: typeof fetch = fetch
): Promise<Invite[]> {
	return unwrap(
		await api(fetcher).GET('/api/v1/groups/{groupId}/invites', { params: { path: { groupId } } })
	);
}

/** A new invite with its token, which the server shows only this once. */
export async function createInvite(
	groupId: string,
	options: { expiresInHours: number; maxUses: number | null; placeholderId: string | null }
): Promise<CreatedInvite> {
	return unwrap(
		await api().POST('/api/v1/groups/{groupId}/invites', {
			params: { path: { groupId } },
			body: options
		})
	);
}

export async function revokeInvite(groupId: string, inviteId: string): Promise<void> {
	unwrap(
		await api().DELETE('/api/v1/groups/{groupId}/invites/{inviteId}', {
			params: { path: { groupId, inviteId } }
		})
	);
}

/** What the invite leads to; works without a session. */
export async function previewInvite(token: string): Promise<InvitePreview> {
	return unwrap(await api().POST('/api/v1/invites/preview', { body: { token } }));
}

export async function acceptInvite(token: string): Promise<AcceptedInvite> {
	return unwrap(await api().POST('/api/v1/invites/accept', { body: { token } }));
}

/** The link to share: `<origin>/invite#<token>`. */
export function inviteLink(origin: string, token: string): string {
	return `${origin}/invite#${token}`;
}

/**
 * The same invite for the Schplitt app (ADR 0004): its own scheme, with the
 * server's address, which the app's link alone would not tell it, and the
 * token again in the fragment.
 */
export function appInviteLink(origin: string, token: string): string {
	return `schplitt://invite?server=${encodeURIComponent(origin)}#${token}`;
}

/** The token in a link's fragment, or null if there is none. */
export function tokenFromHash(hash: string): string | null {
	const token = hash.replace(/^#/, '').trim();
	return token === '' ? null : token;
}

// Signing in leaves the app for the identity provider and comes back to
// `/invite` without the fragment, so the token waits in the tab's session
// storage. Storage may be unavailable (private mode, blocked site data);
// then signing in only needs the link opened once more.
const PENDING_KEY = 'schplitt.pendingInvite';

export function keepPendingToken(token: string): void {
	try {
		sessionStorage.setItem(PENDING_KEY, token);
	} catch {
		// See above.
	}
}

export function pendingToken(): string | null {
	try {
		return sessionStorage.getItem(PENDING_KEY);
	} catch {
		return null;
	}
}

export function forgetPendingToken(): void {
	try {
		sessionStorage.removeItem(PENDING_KEY);
	} catch {
		// See above.
	}
}

/**
 * When the invite expires, for `Intl.RelativeTimeFormat`: in minutes under an
 * hour (at least one), in hours under two days, in days after that, each
 * rounded down.
 */
export function expiresIn(
	expiresAt: string,
	now: Date
): { value: number; unit: 'minute' | 'hour' | 'day' } {
	const minutes = Math.max(1, Math.floor((Date.parse(expiresAt) - now.getTime()) / 60_000));
	if (minutes < 60) return { value: minutes, unit: 'minute' };
	const hours = Math.floor(minutes / 60);
	if (hours < 48) return { value: hours, unit: 'hour' };
	return { value: Math.floor(hours / 24), unit: 'day' };
}

/** When an invite stops working, as date and time in the locale. */
export function formatExpiry(expiresAt: string, locale: string): string {
	return new Intl.DateTimeFormat(locale, { dateStyle: 'medium', timeStyle: 'short' }).format(
		new Date(expiresAt)
	);
}
