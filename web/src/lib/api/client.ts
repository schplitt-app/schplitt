// The typed API client. Only feature modules use it (see web/CLAUDE.md);
// they turn its answers into values or an ApiError.

import createClient from 'openapi-fetch';

import type { components, paths } from './schema.js';

export type Problem = components['schemas']['Problem'];

/** An answer other than 2xx, with the server's problem details (RFC 9457). */
export class ApiError extends Error {
	readonly status: number;
	/** Stable reason such as `version_conflict`, if the server gave one. */
	readonly code: string | undefined;

	constructor(status: number, problem?: Partial<Problem>) {
		super(problem?.detail ?? problem?.title ?? `HTTP ${status}`);
		this.name = 'ApiError';
		this.status = status;
		this.code = problem?.code;
	}
}

/**
 * A client for the same origin. The browser sends the session cookie by
 * itself (ADR 0002); `fetcher` is SvelteKit's `fetch` in load functions.
 */
export function api(fetcher: typeof fetch = fetch) {
	return createClient<paths>({ fetch: fetcher, headers: { accept: 'application/json' } });
}

/**
 * The data of a successful answer; throws an ApiError otherwise. A network
 * failure stays the TypeError fetch throws.
 */
export function unwrap<T>(result: { data?: T; error?: unknown; response: Response }): T {
	if (result.response.ok) {
		return result.data as T;
	}
	throw new ApiError(result.response.status, asProblem(result.error));
}

function asProblem(body: unknown): Partial<Problem> | undefined {
	return typeof body === 'object' && body !== null ? (body as Partial<Problem>) : undefined;
}
