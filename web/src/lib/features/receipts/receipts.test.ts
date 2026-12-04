import { describe, expect, it } from 'vitest';

import { ApiError } from '#lib/api/client.js';

import {
	fileKind,
	formatSize,
	isShownInline,
	refusedForGood,
	scaledSize,
	uuidv7
} from './receipts.js';

describe('uuidv7', () => {
	it('is a version 7 UUID with the time in front', () => {
		const id = uuidv7(Date.UTC(2026, 10, 8, 12, 0, 0));
		expect(id).toMatch(/^[0-9a-f]{8}-[0-9a-f]{4}-7[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/);
		const millis = parseInt(id.replace(/-/g, '').slice(0, 12), 16);
		expect(millis).toBe(Date.UTC(2026, 10, 8, 12, 0, 0));
	});

	it('sorts by time and differs each time', () => {
		const earlier = uuidv7(1_000);
		const later = uuidv7(2_000);
		expect(earlier < later).toBe(true);
		expect(uuidv7(1_000)).not.toBe(earlier);
	});
});

describe('fileKind', () => {
	it('goes by the type the browser gives', () => {
		expect(fileKind({ type: 'application/pdf', name: 'a' })).toBe('pdf');
		expect(fileKind({ type: 'image/jpeg', name: 'a.pdf' })).toBe('image');
		expect(fileKind({ type: 'image/heif', name: 'a' })).toBe('heic');
		expect(fileKind({ type: 'text/plain', name: 'a.txt' })).toBeNull();
	});

	it('falls back on the name when the type is missing', () => {
		expect(fileKind({ type: '', name: 'IMG_0001.HEIC' })).toBe('heic');
		expect(fileKind({ type: '', name: 'bill.pdf' })).toBe('pdf');
		expect(fileKind({ type: '', name: 'IMG_1234.JPG' })).toBe('image');
		expect(fileKind({ type: '', name: 'bill' })).toBeNull();
	});
});

describe('scaledSize', () => {
	it('shrinks the longest edge to the limit and keeps the shape', () => {
		expect(scaledSize(4032, 3024, 2560)).toEqual({ width: 2560, height: 1920 });
		expect(scaledSize(1000, 5000, 2560)).toEqual({ width: 512, height: 2560 });
	});

	it('never enlarges', () => {
		expect(scaledSize(800, 600, 2560)).toEqual({ width: 800, height: 600 });
	});
});

describe('formatSize', () => {
	it('uses kB below a megabyte and MB above', () => {
		expect(formatSize(845_000, 'de')).toBe('845 kB');
		expect(formatSize(1_234_567, 'de')).toBe('1,2 MB');
		expect(formatSize(10 * 1024 * 1024, 'en')).toBe('10 MB');
	});
});

describe('isShownInline', () => {
	it('shows JPEG and PNG, not HEIC or PDF', () => {
		expect(isShownInline({ mediaType: 'image/jpeg' })).toBe(true);
		expect(isShownInline({ mediaType: 'image/png' })).toBe(true);
		expect(isShownInline({ mediaType: 'image/heic' })).toBe(false);
		expect(isShownInline({ mediaType: 'application/pdf' })).toBe(false);
	});
});

describe('refusedForGood', () => {
	it('gives up on answers that would come again, not on failures that pass', () => {
		expect(refusedForGood(new ApiError(413, { code: 'receipt_too_large' }))).toBe(true);
		expect(refusedForGood(new ApiError(409, { code: 'too_many_receipts' }))).toBe(true);
		expect(refusedForGood(new ApiError(403))).toBe(true);
		expect(refusedForGood(new ApiError(500))).toBe(false);
		expect(refusedForGood(new ApiError(400, { code: 'incomplete_body' }))).toBe(false);
		expect(refusedForGood(new TypeError('Failed to fetch'))).toBe(false);
	});
});
