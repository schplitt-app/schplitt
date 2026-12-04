// Runs in Chromium (vitest browser mode): preparing a file needs a canvas.

import { describe, expect, it } from 'vitest';

import { RECEIPT_MAX_BYTES, prepareFile } from './receipts.js';

/** A JPEG photo of the given size with an EXIF segment naming a place. */
async function photoWithExif(width: number, height: number): Promise<File> {
	const canvas = document.createElement('canvas');
	canvas.width = width;
	canvas.height = height;
	const context = canvas.getContext('2d')!;
	context.fillStyle = '#c33';
	context.fillRect(0, 0, width, height);
	const jpeg = await new Promise<Blob>((done) =>
		canvas.toBlob((blob) => done(blob!), 'image/jpeg')
	);
	const bytes = new Uint8Array(await jpeg.arrayBuffer());
	const payload = new TextEncoder().encode('Exif\0\0GPS 48.137N 11.575E');
	const segment = new Uint8Array([0xff, 0xe1, 0, payload.length + 2, ...payload]);
	// Right after the start of image (FF D8).
	const tagged = new Uint8Array([...bytes.slice(0, 2), ...segment, ...bytes.slice(2)]);
	return new File([tagged], 'photo.jpg', { type: 'image/jpeg' });
}

function contains(haystack: Uint8Array, text: string): boolean {
	return new TextDecoder('latin1').decode(haystack).includes(text);
}

describe('prepareFile', () => {
	it('draws a photo again as a smaller JPEG without its metadata', async () => {
		const photo = await photoWithExif(4000, 3000);
		expect(contains(new Uint8Array(await photo.arrayBuffer()), 'GPS')).toBe(true);

		const prepared = await prepareFile(photo);

		expect(prepared.ok).toBe(true);
		if (!prepared.ok) return;
		expect(prepared.file.type).toBe('image/jpeg');
		const bytes = new Uint8Array(await prepared.file.arrayBuffer());
		expect(contains(bytes, 'Exif')).toBe(false);
		expect(contains(bytes, 'GPS')).toBe(false);
		const bitmap = await createImageBitmap(prepared.file);
		expect([bitmap.width, bitmap.height]).toEqual([2560, 1920]);
	});

	it('sends PDFs as they are', async () => {
		const pdf = new File(['%PDF-1.7\n'], 'bill.pdf', { type: 'application/pdf' });
		expect(await prepareFile(pdf)).toEqual({ ok: true, file: pdf });
	});

	it('sends HEIC photos the browser cannot read as they are', async () => {
		const heic = new File([new Uint8Array(64)], 'IMG_0001.HEIC', { type: '' });
		expect(await prepareFile(heic)).toEqual({ ok: true, file: heic });
	});

	it('refuses other files and files over the limit', async () => {
		const text = new File(['hello'], 'note.txt', { type: 'text/plain' });
		expect(await prepareFile(text)).toEqual({ ok: false, problem: 'not_a_receipt' });

		const broken = new File(['no image'], 'photo.png', { type: 'image/png' });
		expect(await prepareFile(broken)).toEqual({ ok: false, problem: 'not_a_receipt' });

		const large = new File([new Uint8Array(RECEIPT_MAX_BYTES + 1)], 'scan.pdf', {
			type: 'application/pdf'
		});
		expect(await prepareFile(large)).toEqual({ ok: false, problem: 'receipt_too_large' });
	});
});
