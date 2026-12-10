// Photos and PDFs kept with an expense (ADR 0006).

import { ApiError, api, unwrap } from '#lib/api/client.js';
import type { components } from '#lib/api/schema.js';

export type Receipt = components['schemas']['ReceiptResponse'];
export type ReceiptLimits = components['schemas']['ReceiptLimitsResponse'];

/** The server's default limit (`RECEIPT_MAX_BYTES`); it checks again. */
export const RECEIPT_MAX_BYTES = 10 * 1024 * 1024;
/** Receipts per expense, as the server allows. */
export const RECEIPTS_PER_EXPENSE = 10;

/** What a server takes by default, until it has said. */
export const DEFAULT_LIMITS: ReceiptLimits = {
	maxBytes: RECEIPT_MAX_BYTES,
	maxPerExpense: RECEIPTS_PER_EXPENSE
};

let limits: Promise<ReceiptLimits> | null = null;

/**
 * What receipts the server takes, asked once per page load. If it cannot
 * be asked, the defaults; the server checks again anyway.
 */
export function receiptLimits(): Promise<ReceiptLimits> {
	limits ??= api()
		.GET('/api/v1/receipt-limits')
		.then(unwrap)
		.catch(() => {
			limits = null;
			return DEFAULT_LIMITS;
		});
	return limits;
}

/** Forgets the limits asked for, so tests start afresh. */
export function forgetReceiptLimits(): void {
	limits = null;
}
/** Longest edge of a photo after it is made smaller. */
export const PHOTO_MAX_EDGE = 2560;
const PHOTO_QUALITY = 0.85;

/** What the file picker offers; the server goes by the content. */
export const RECEIPT_ACCEPT = 'image/*,.heic,.heif,application/pdf';

/** Why a file cannot become a receipt, before it is sent. */
export type ReceiptProblem = 'not_a_receipt' | 'receipt_too_large';

export type PreparedFile = { ok: true; file: Blob } | { ok: false; problem: ReceiptProblem };

/** A new UUIDv7 (RFC 9562): the server takes it as the receipt's ID. */
export function uuidv7(now: number = Date.now()): string {
	const bytes = crypto.getRandomValues(new Uint8Array(16));
	let time = now;
	for (let index = 5; index >= 0; index--) {
		bytes[index] = time % 256;
		time = Math.floor(time / 256);
	}
	bytes[6] = 0x70 | (bytes[6] & 0x0f);
	bytes[8] = 0x80 | (bytes[8] & 0x3f);
	const hex = Array.from(bytes, (byte) => byte.toString(16).padStart(2, '0')).join('');
	return `${hex.slice(0, 8)}-${hex.slice(8, 12)}-${hex.slice(12, 16)}-${hex.slice(16, 20)}-${hex.slice(20)}`;
}

/** What a picked file seems to be, by its type or, if missing, its name. */
export function fileKind(file: { type: string; name: string }): 'pdf' | 'heic' | 'image' | null {
	const type = file.type.toLowerCase();
	const name = file.name.toLowerCase();
	if (type === 'application/pdf' || (!type && name.endsWith('.pdf'))) return 'pdf';
	if (type === 'image/heic' || type === 'image/heif' || /\.hei[cf]$/.test(name)) return 'heic';
	if (type.startsWith('image/') || (!type && /\.(jpe?g|png|webp|gif)$/.test(name))) return 'image';
	return null;
}

/**
 * Whether the server will refuse the same upload again: not a receipt,
 * too large, too many, no permission, or the expense is gone. Other
 * errors, such as a lost connection, may pass on another try.
 */
export function refusedForGood(cause: unknown): boolean {
	return cause instanceof ApiError && [403, 404, 409, 413, 422].includes(cause.status);
}

/** The size a photo is drawn at: its longest edge at most `maxEdge`. */
export function scaledSize(
	width: number,
	height: number,
	maxEdge: number = PHOTO_MAX_EDGE
): { width: number; height: number } {
	const scale = Math.min(1, maxEdge / Math.max(width, height));
	return {
		width: Math.max(1, Math.round(width * scale)),
		height: Math.max(1, Math.round(height * scale))
	};
}

/**
 * The file to upload. Photos the browser can read are drawn again as a
 * smaller JPEG, which also drops their metadata (EXIF, with the place it
 * was taken). PDFs, and HEIC photos the browser cannot read, go as they
 * are.
 */
export async function prepareFile(
	file: File,
	maxBytes: number = RECEIPT_MAX_BYTES
): Promise<PreparedFile> {
	const kind = fileKind(file);
	if (kind === null) return { ok: false, problem: 'not_a_receipt' };
	let prepared: Blob = file;
	if (kind !== 'pdf') {
		const photo = await redrawPhoto(file);
		if (photo) {
			prepared = photo;
		} else if (kind === 'image') {
			return { ok: false, problem: 'not_a_receipt' };
		}
	}
	return prepared.size > maxBytes
		? { ok: false, problem: 'receipt_too_large' }
		: { ok: true, file: prepared };
}

/** The photo as a JPEG, or `null` if the browser cannot read it. */
async function redrawPhoto(file: File): Promise<Blob | null> {
	let bitmap: ImageBitmap;
	try {
		// Turns the photo upright as its EXIF says, before EXIF is dropped.
		bitmap = await createImageBitmap(file, { imageOrientation: 'from-image' });
	} catch {
		return null;
	}
	try {
		const { width, height } = scaledSize(bitmap.width, bitmap.height);
		const canvas = document.createElement('canvas');
		canvas.width = width;
		canvas.height = height;
		const context = canvas.getContext('2d');
		if (!context) return null;
		// JPEG has no transparency; a transparent PNG would turn black.
		context.fillStyle = '#fff';
		context.fillRect(0, 0, width, height);
		context.drawImage(bitmap, 0, 0, width, height);
		return await new Promise((done) => canvas.toBlob(done, 'image/jpeg', PHOTO_QUALITY));
	} finally {
		bitmap.close();
	}
}

/** A file size for people, such as „1,2 MB“. */
export function formatSize(bytes: number, locale: string): string {
	const [unit, value] = bytes < 1_000_000 ? ['kilobyte', bytes / 1000] : ['megabyte', bytes / 1e6];
	return new Intl.NumberFormat(locale, {
		style: 'unit',
		unit,
		maximumFractionDigits: value < 10 ? 1 : 0
	}).format(value);
}

/** Where the browser loads the file from; the session cookie comes along. */
export function receiptUrl(groupId: string, expenseId: string, receiptId: string): string {
	return `/api/v1/groups/${encodeURIComponent(groupId)}/expenses/${encodeURIComponent(expenseId)}/receipts/${encodeURIComponent(receiptId)}`;
}

/**
 * A small JPEG of a photo receipt; the server answers 404 for receipts
 * without one (HEIC, PDF, older photos), so show the file then.
 */
export function thumbnailUrl(groupId: string, expenseId: string, receiptId: string): string {
	return `${receiptUrl(groupId, expenseId, receiptId)}/thumbnail`;
}

/** Whether the browser can show the file; PDFs and HEIC are downloaded. */
export function isShownInline(receipt: Pick<Receipt, 'mediaType'>): boolean {
	return receipt.mediaType === 'image/jpeg' || receipt.mediaType === 'image/png';
}

/** The expense's receipts, oldest first. */
export async function listReceipts(groupId: string, expenseId: string): Promise<Receipt[]> {
	return unwrap(
		await api().GET('/api/v1/groups/{groupId}/expenses/{expenseId}/receipts', {
			params: { path: { groupId, expenseId } }
		})
	);
}

/**
 * Uploads a file under the ID the client chose; sending the same file
 * under the same ID again is safe.
 */
export async function uploadReceipt(
	groupId: string,
	expenseId: string,
	receiptId: string,
	file: Blob
): Promise<Receipt> {
	return unwrap(
		await api().PUT('/api/v1/groups/{groupId}/expenses/{expenseId}/receipts/{receiptId}', {
			params: { path: { groupId, expenseId, receiptId } },
			// The generated type says string for binary bodies; fetch sends
			// the bytes as they are. Read into memory first: WebKit does not
			// show Blob bodies to request interception, so tests could not
			// see them.
			body: (await file.arrayBuffer()) as unknown as string,
			bodySerializer: (body) => body,
			headers: { 'content-type': 'application/octet-stream' }
		})
	);
}

export async function deleteReceipt(
	groupId: string,
	expenseId: string,
	receipt: Pick<Receipt, 'id' | 'version'>
): Promise<void> {
	unwrap(
		await api().DELETE('/api/v1/groups/{groupId}/expenses/{expenseId}/receipts/{receiptId}', {
			params: {
				path: { groupId, expenseId, receiptId: receipt.id },
				query: { version: receipt.version }
			}
		})
	);
}
