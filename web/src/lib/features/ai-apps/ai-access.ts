// What the user lets AI agents do (ADR 0012): their own limit, the AI apps
// that signed in for them, which reach nothing until the user approves
// them, and keys for clients without OAuth. Group owners set a limit for
// the group as well; the lower one counts.

import { ApiError, api, unwrap } from '#lib/api/client.js';
import type { components } from '#lib/api/schema.js';
import { m } from '#lib/paraglide/messages.js';

export type AgentAccess = components['schemas']['AgentAccessDto'];
export type AgentSettings = components['schemas']['AgentSettingsResponse'];
export type AgentApp = components['schemas']['AgentAppResponse'];
export type AgentKey = components['schemas']['AgentKeyResponse'];
export type CreatedAgentKey = components['schemas']['CreatedAgentKeyResponse'];

/** From nothing to changing others' entries. */
export const accessLevels: readonly AgentAccess[] = ['none', 'read', 'add', 'editOwn', 'editAll'];

const LABELS: Record<AgentAccess, () => string> = {
	none: m.ai_access_none,
	read: m.ai_access_read,
	add: m.ai_access_add,
	editOwn: m.ai_access_edit_own,
	editAll: m.ai_access_edit_all
};

export function accessLabel(level: AgentAccess): string {
	return LABELS[level]();
}

/** Days a key lives unless the user picks another lifetime. */
export const DEFAULT_KEY_DAYS = 90;
/** The longest lifetime the server takes. */
export const MAX_KEY_DAYS = 365;

/** Key names have 1 to 100 characters once trimmed, as the server checks. */
export function isValidKeyName(name: string): boolean {
	const length = [...name.trim()].length;
	return length >= 1 && length <= 100;
}

/** The user's settings; `null` from servers before them. */
export async function getAgentSettings(): Promise<AgentSettings | null> {
	try {
		return unwrap(await api().GET('/api/v1/me/ai'));
	} catch (cause) {
		if (cause instanceof ApiError && cause.status === 404) {
			return null;
		}
		throw cause;
	}
}

/** Sets the user's own limit for all their AI agents. */
export async function setAgentAccess(access: AgentAccess): Promise<AgentSettings> {
	return unwrap(await api().PATCH('/api/v1/me/ai', { body: { access } }));
}

/** Lets the app in (`true`) or refuses it; either can change later. */
export async function decideAgentApp(app: Pick<AgentApp, 'id'>, approve: boolean): Promise<void> {
	const params = { params: { path: { appId: app.id } } };
	if (approve) {
		unwrap(await api().POST('/api/v1/me/ai/apps/{appId}/approve', params));
	} else {
		unwrap(await api().POST('/api/v1/me/ai/apps/{appId}/reject', params));
	}
}

/** Disconnects the app; when it signs in again, the user is asked again. */
export async function removeAgentApp(app: Pick<AgentApp, 'id'>): Promise<void> {
	unwrap(await api().DELETE('/api/v1/me/ai/apps/{appId}', { params: { path: { appId: app.id } } }));
}

/** A new key; its token is shown only this once. */
export async function createAgentKey(name: string, days: number): Promise<CreatedAgentKey> {
	return unwrap(await api().POST('/api/v1/me/ai/keys', { body: { name: name.trim(), days } }));
}

export async function revokeAgentKey(key: Pick<AgentKey, 'id'>): Promise<void> {
	unwrap(await api().DELETE('/api/v1/me/ai/keys/{keyId}', { params: { path: { keyId: key.id } } }));
}
