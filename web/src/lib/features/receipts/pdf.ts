// PDF receipts shown in the page with pdf.js (ADR 0006). The library and
// its worker are loaded only when a PDF is opened. It draws pages on a
// canvas and runs nothing from the file: no scripts, no forms (pdf.js 6
// uses no eval), so the server's Content Security Policy holds.

import type { PDFDocumentProxy } from 'pdfjs-dist';

/** More pages are not drawn; the file can be downloaded instead. */
export const MAX_PAGES = 20;

/** A PDF that is loaded; `close` frees it and its worker. */
export interface OpenPdf {
	document: PDFDocumentProxy;
	close: () => Promise<void>;
}

/** Loads the PDF at `url` (the session cookie comes along). */
export async function openPdf(url: string): Promise<OpenPdf> {
	const [pdfjs, worker] = await Promise.all([
		import('pdfjs-dist'),
		import('pdfjs-dist/build/pdf.worker.min.mjs?url')
	]);
	pdfjs.GlobalWorkerOptions.workerSrc = worker.default;
	const response = await fetch(url, { credentials: 'same-origin' });
	if (!response.ok) throw new Error(`The PDF did not load: ${response.status}`);
	const data = new Uint8Array(await response.arrayBuffer());
	const task = pdfjs.getDocument({ data, enableXfa: false });
	return { document: await task.promise, close: () => task.destroy() };
}

/** Draws page `number` (from 1) into the canvas, `width` CSS pixels wide. */
export async function drawPage(
	document: PDFDocumentProxy,
	number: number,
	canvas: HTMLCanvasElement,
	width: number
): Promise<void> {
	const page = await document.getPage(number);
	const unscaled = page.getViewport({ scale: 1 });
	const ratio = globalThis.devicePixelRatio || 1;
	const viewport = page.getViewport({ scale: (width / unscaled.width) * ratio });
	canvas.width = Math.floor(viewport.width);
	canvas.height = Math.floor(viewport.height);
	canvas.style.aspectRatio = `${unscaled.width} / ${unscaled.height}`;
	await page.render({ canvas, viewport }).promise;
	page.cleanup();
}
