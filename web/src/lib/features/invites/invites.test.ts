import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest';

import {
	appInviteLink,
	expiresIn,
	forgetPendingToken,
	inviteLink,
	keepPendingToken,
	pendingToken,
	tokenFromHash
} from './invites';

describe('inviteLink and tokenFromHash', () => {
	it('carry the token in the fragment and read it back', () => {
		const link = inviteLink('https://schplitt.example', 'abc_123-XYZ');
		expect(link).toBe('https://schplitt.example/invite#abc_123-XYZ');
		expect(tokenFromHash(new URL(link).hash)).toBe('abc_123-XYZ');
		expect(tokenFromHash('')).toBeNull();
		expect(tokenFromHash('#')).toBeNull();
	});
});

describe('appInviteLink', () => {
	it('names the server and carries the token in the fragment', () => {
		const link = new URL(appInviteLink('http://localhost:8080', 'abc_123-XYZ'));
		expect(link.protocol).toBe('schplitt:');
		expect(link.searchParams.get('server')).toBe('http://localhost:8080');
		expect(tokenFromHash(link.hash)).toBe('abc_123-XYZ');
	});
});

describe('pending token', () => {
	beforeEach(() => {
		const items = new Map<string, string>();
		vi.stubGlobal('sessionStorage', {
			getItem: (key: string) => items.get(key) ?? null,
			setItem: (key: string, value: string) => items.set(key, value),
			removeItem: (key: string) => items.delete(key)
		});
	});
	afterEach(() => vi.unstubAllGlobals());

	it('waits in session storage until it is forgotten', () => {
		expect(pendingToken()).toBeNull();
		keepPendingToken('secret');
		expect(pendingToken()).toBe('secret');
		forgetPendingToken();
		expect(pendingToken()).toBeNull();
	});

	it('does without storage when the browser blocks it', () => {
		vi.stubGlobal('sessionStorage', {
			getItem: () => {
				throw new DOMException('blocked', 'SecurityError');
			},
			setItem: () => {
				throw new DOMException('blocked', 'SecurityError');
			},
			removeItem: () => {
				throw new DOMException('blocked', 'SecurityError');
			}
		});
		expect(() => keepPendingToken('secret')).not.toThrow();
		expect(pendingToken()).toBeNull();
		expect(() => forgetPendingToken()).not.toThrow();
	});
});

describe('expiresIn', () => {
	const now = new Date('2026-11-08T12:00:00Z');

	it('counts minutes under an hour, hours under two days, then days', () => {
		expect(expiresIn('2026-11-08T12:00:30Z', now)).toEqual({ value: 1, unit: 'minute' });
		expect(expiresIn('2026-11-08T12:59:00Z', now)).toEqual({ value: 59, unit: 'minute' });
		expect(expiresIn('2026-11-08T13:00:00Z', now)).toEqual({ value: 1, unit: 'hour' });
		expect(expiresIn('2026-11-10T11:59:00Z', now)).toEqual({ value: 47, unit: 'hour' });
		expect(expiresIn('2026-11-15T12:00:00Z', now)).toEqual({ value: 7, unit: 'day' });
	});

	it('says at least one minute for invites about to expire', () => {
		expect(expiresIn('2026-11-08T11:00:00Z', now)).toEqual({ value: 1, unit: 'minute' });
	});
});
