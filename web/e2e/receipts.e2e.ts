import { expect, test, type Page, type Request } from '@playwright/test';

import type { components } from '../src/lib/api/schema.js';
import { dinner, groceries, problem, rome, serveGroup, signIn } from './fake-server.js';

test.use({ locale: 'de-DE' });

type Receipt = components['schemas']['ReceiptResponse'];

const groupPath = `/groups/${rome.id}`;
const UUID_V7 = /^[0-9a-f]{8}-[0-9a-f]{4}-7[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/;

/** A red 1×1 PNG. */
const PNG = Buffer.from(
	'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==',
	'base64'
);

const photo: Receipt = {
	id: '00000000-0000-7000-8000-0000000000d1',
	expenseId: dinner.id,
	mediaType: 'image/jpeg',
	size: 845_000,
	sha256: 'a'.repeat(64),
	createdBy: dinner.createdBy,
	version: 1
};

const scan: Receipt = {
	...photo,
	id: '00000000-0000-7000-8000-0000000000d2',
	mediaType: 'application/pdf',
	size: 1_234_567,
	version: 2
};

function receiptPath(expenseId: string, receiptId = '') {
	return `/api/v1/groups/${rome.id}/expenses/${expenseId}/receipts/${receiptId}`;
}

/**
 * Answers uploads as the server would, after `failures` errors with
 * `failStatus` (and `failCode`).
 */
async function serveUploads(
	page: Page,
	expenseId: string,
	failures = 0,
	failStatus = 500,
	failCode?: string
) {
	const uploads: { id: string; type: string | null; body: Buffer }[] = [];
	await page.route(
		(url) => url.pathname.startsWith(receiptPath(expenseId)),
		async (route) => {
			const request = route.request();
			if (request.method() !== 'PUT') return route.fallback();
			const id = new URL(request.url()).pathname.split('/').pop()!;
			if (failures > 0) {
				failures -= 1;
				return problem(route, failStatus, failCode);
			}
			const body = request.postDataBuffer() ?? Buffer.alloc(0);
			uploads.push({ id, type: await request.headerValue('content-type'), body });
			return route.fulfill({
				status: 201,
				json: { ...photo, id, expenseId, size: body.length } satisfies Receipt
			});
		}
	);
	return uploads;
}

async function attach(page: Page, files: { name: string; mimeType: string; buffer: Buffer }[]) {
	const chooser = page.waitForEvent('filechooser');
	await page.getByRole('button', { name: 'Beleg anhängen' }).click();
	await (await chooser).setFiles(files);
}

async function openFirstEntry(page: Page) {
	await page
		.getByRole('region', { name: 'Ausgaben und Zahlungen' })
		.locator('ul > li > button')
		.first()
		.click();
}

function receiptRows(page: Page) {
	return page.getByRole('dialog').getByRole('list', { name: 'Belege' }).getByRole('listitem');
}

test('attaches photos to a new expense and uploads them once it is saved', async ({ page }) => {
	await signIn(page);
	await serveGroup(page, rome);
	const order: string[] = [];
	page.on('request', (request: Request) => {
		if (request.method() !== 'GET') order.push(request.method());
	});
	await page.route(`/api/v1/groups/${rome.id}/expenses`, (route) =>
		route.fulfill({ status: 201, json: dinner })
	);
	const uploads = await serveUploads(page, dinner.id);
	await page.goto(groupPath);

	await page.getByRole('button', { name: 'Ausgabe oder Zahlung eintragen' }).click();
	const dialog = page.getByRole('dialog', { name: 'Ausgabe erfassen' });
	await expect(dialog.getByText('Fotos werden verkleinert, Aufnahmeort')).toBeVisible();
	await dialog.getByLabel('Wofür?').fill('Abendessen');
	await dialog.getByLabel('Betrag', { exact: true }).fill('90');

	await attach(page, [
		{ name: 'bon.png', mimeType: 'image/png', buffer: PNG },
		{ name: 'notiz.txt', mimeType: 'text/plain', buffer: Buffer.from('hallo') }
	]);
	await expect(receiptRows(page)).toHaveCount(2);
	await expect(receiptRows(page).nth(0)).toContainText('bon.png');
	await expect(receiptRows(page).nth(0)).toContainText('wird mit der Ausgabe gespeichert');
	await expect(receiptRows(page).nth(1)).toContainText(
		'Das ist kein Foto (JPEG, PNG, HEIC) und kein PDF.'
	);
	await dialog.getByRole('button', { name: 'notiz.txt entfernen' }).click();
	await expect(receiptRows(page)).toHaveCount(1);
	expect(uploads).toHaveLength(0);

	await dialog.getByRole('button', { name: 'Speichern' }).click();
	await expect(dialog).toBeHidden();
	expect(order).toEqual(['POST', 'PUT']);
	expect(uploads).toHaveLength(1);
	expect(uploads[0].id).toMatch(UUID_V7);
	expect(uploads[0].type).toBe('application/octet-stream');
	// Drawn again as a JPEG, which leaves the metadata behind.
	expect([...uploads[0].body.subarray(0, 3)]).toEqual([0xff, 0xd8, 0xff]);
});

test('keeps the dialog open when a receipt fails after the expense is saved', async ({ page }) => {
	await signIn(page);
	let listed = 0;
	await serveGroup(page, rome, () => {
		listed += 1;
		return { entries: [], nextCursor: null };
	});
	await page.route(`/api/v1/groups/${rome.id}/expenses`, (route) =>
		route.fulfill({ status: 201, json: dinner })
	);
	let changed: Record<string, unknown> | undefined;
	await page.route(`/api/v1/groups/${rome.id}/expenses/${dinner.id}`, (route) => {
		changed = route.request().postDataJSON();
		return route.fulfill({ json: { ...dinner, version: 4 } });
	});
	const uploads = await serveUploads(page, dinner.id, 1);
	await page.goto(groupPath);
	await expect.poll(() => listed).toBe(1);

	await page.getByRole('button', { name: 'Ausgabe oder Zahlung eintragen' }).click();
	const dialog = page.getByRole('dialog', { name: 'Ausgabe erfassen' });
	await dialog.getByLabel('Wofür?').fill('Abendessen');
	await dialog.getByLabel('Betrag', { exact: true }).fill('90');
	await attach(page, [{ name: 'bon.png', mimeType: 'image/png', buffer: PNG }]);
	await expect(receiptRows(page)).toContainText('wird mit der Ausgabe gespeichert');

	await dialog.getByRole('button', { name: 'Speichern' }).click();
	await expect(
		dialog.getByText('Die Ausgabe ist gespeichert, aber nicht alle Belege')
	).toBeVisible();
	await expect(receiptRows(page)).toContainText('Fehler auf dem Server.');
	// The new expense shows behind the dialog.
	await expect.poll(() => listed).toBe(2);

	// The created expense can be deleted from here.
	await expect(dialog.getByRole('button', { name: 'Löschen', exact: true })).toBeVisible();

	// Saving again only retries the receipt: the expense did not change.
	await dialog.getByRole('button', { name: 'Speichern' }).click();
	await expect(dialog).toBeHidden();
	expect(changed).toBeUndefined();
	expect(uploads).toHaveLength(1);
});

test('changes the created expense when it was edited before saving again', async ({ page }) => {
	await signIn(page);
	await serveGroup(page, rome);
	await page.route(`/api/v1/groups/${rome.id}/expenses`, (route) =>
		route.fulfill({ status: 201, json: dinner })
	);
	let changed: Record<string, unknown> | undefined;
	await page.route(`/api/v1/groups/${rome.id}/expenses/${dinner.id}`, (route) => {
		changed = route.request().postDataJSON();
		return route.fulfill({ json: { ...dinner, version: 4 } });
	});
	await serveUploads(page, dinner.id, 1);
	await page.goto(groupPath);

	await page.getByRole('button', { name: 'Ausgabe oder Zahlung eintragen' }).click();
	const dialog = page.getByRole('dialog', { name: 'Ausgabe erfassen' });
	await dialog.getByLabel('Wofür?').fill('Abendessen');
	await dialog.getByLabel('Betrag', { exact: true }).fill('90');
	await attach(page, [{ name: 'bon.png', mimeType: 'image/png', buffer: PNG }]);
	await dialog.getByRole('button', { name: 'Speichern' }).click();
	await expect(dialog.getByText('Die Ausgabe ist gespeichert, aber')).toBeVisible();

	await dialog.getByLabel('Wofür?').fill('Abendessen am Hafen');
	await dialog.getByRole('button', { name: 'Speichern' }).click();
	await expect(dialog).toBeHidden();
	expect(changed).toMatchObject({ version: 3, title: 'Abendessen am Hafen' });
});

test('does not offer to retry a file the server refuses', async ({ page }) => {
	await signIn(page);
	await serveGroup(page, rome, [dinner]);
	const uploads = await serveUploads(page, dinner.id, 1, 413, 'receipt_too_large');
	await page.goto(groupPath);

	await openFirstEntry(page);
	const dialog = page.getByRole('dialog', { name: 'Ausgabe bearbeiten' });
	await attach(page, [{ name: 'scan.png', mimeType: 'image/png', buffer: PNG }]);
	await expect(receiptRows(page)).toContainText('Die Datei ist zu groß für den Server.');
	await expect(dialog.getByRole('button', { name: 'Noch einmal hochladen' })).toHaveCount(0);

	// Saving is not held up by it.
	await page.route(`/api/v1/groups/${rome.id}/expenses/${dinner.id}`, (route) =>
		route.fulfill({ json: dinner })
	);
	await dialog.getByRole('button', { name: 'Speichern' }).click();
	await expect(dialog).toBeHidden();
	expect(uploads).toHaveLength(0);
});

test('shows, uploads and deletes the receipts of an expense', async ({ page }) => {
	await signIn(page);
	await serveGroup(page, rome, [dinner], { receipts: { [dinner.id]: [photo, scan] } });
	await page.route(receiptPath(dinner.id, photo.id), (route) =>
		route.request().method() === 'GET'
			? route.fulfill({ contentType: 'image/png', body: PNG })
			: route.fallback()
	);
	let deleted: URL | undefined;
	await page.route(
		(url) => url.pathname === receiptPath(dinner.id, scan.id),
		(route) => {
			deleted = new URL(route.request().url());
			return route.fulfill({ status: 204 });
		}
	);
	const uploads = await serveUploads(page, dinner.id, 1);
	await page.goto(groupPath);

	await openFirstEntry(page);
	const dialog = page.getByRole('dialog', { name: 'Ausgabe bearbeiten' });
	await expect(receiptRows(page)).toHaveCount(2);
	const photoLink = dialog.getByRole('link', { name: 'Foto · 845 kB' });
	await expect(photoLink).toHaveAttribute('href', receiptPath(dinner.id, photo.id));
	await expect(photoLink).toHaveAttribute('target', '_blank');
	// Without a thumbnail from the server, the tile shows the photo itself.
	await expect(receiptRows(page).first().locator('img')).toHaveAttribute(
		'src',
		receiptPath(dinner.id, photo.id)
	);
	await expect(dialog.getByRole('button', { name: 'PDF · 1,2 MB', exact: true })).toBeVisible();

	// Uploads at once; a failed upload can be sent again.
	await attach(page, [{ name: 'taxi.png', mimeType: 'image/png', buffer: PNG }]);
	await expect(receiptRows(page)).toHaveCount(3);
	await expect(receiptRows(page).nth(2)).toContainText('Fehler auf dem Server');
	await dialog.getByRole('button', { name: 'Noch einmal hochladen' }).click();
	// Stored now: it links to the file.
	await expect(
		receiptRows(page)
			.nth(2)
			.getByRole('link', { name: /^taxi\.png/ })
	).toBeVisible();
	await expect(receiptRows(page).nth(2)).not.toContainText('Fehler');
	expect(uploads).toHaveLength(1);

	await dialog.getByRole('button', { name: 'PDF · 1,2 MB löschen' }).click();
	const confirm = page.getByRole('alertdialog', { name: 'Wirklich löschen?' });
	await expect(confirm).toContainText('Alle in der Gruppe sehen den Beleg dann nicht mehr.');
	await confirm.getByRole('button', { name: 'Löschen' }).click();
	await expect(confirm).toBeHidden();
	await expect(dialog).toBeVisible();
	await expect(receiptRows(page)).toHaveCount(2);
	expect(deleted?.searchParams.get('version')).toBe('2');
});

test('shows receipts read-only to members who may not change the expense', async ({ page }) => {
	await signIn(page);
	const strict = {
		...rome,
		permissions: { ...rome.permissions, membersCanEditAllEntries: false },
		members: rome.members.map((member) => ({ ...member, role: 'member' as const }))
	};
	const groceriesScan = { ...scan, expenseId: groceries.id };
	await serveGroup(page, strict, [groceries], {
		receipts: { [groceries.id]: [groceriesScan] }
	});
	await page.goto(groupPath);

	await openFirstEntry(page);
	const dialog = page.getByRole('dialog', { name: 'Ausgabe bearbeiten' });
	await expect(dialog.getByRole('button', { name: 'PDF · 1,2 MB', exact: true })).toBeVisible();
	await expect(dialog.getByRole('button', { name: 'Beleg anhängen' })).toHaveCount(0);
	await expect(dialog.getByRole('button', { name: /löschen/ })).toHaveCount(0);
});

/** A one-page PDF with the word "Quittung"; pdf.js mends its offsets. */
const PDF = Buffer.from(
	[
		'%PDF-1.4',
		'1 0 obj << /Type /Catalog /Pages 2 0 R >> endobj',
		'2 0 obj << /Type /Pages /Kids [3 0 R] /Count 1 >> endobj',
		'3 0 obj << /Type /Page /Parent 2 0 R /MediaBox [0 0 200 100] /Contents 4 0 R',
		'/Resources << /Font << /F1 5 0 R >> >> >> endobj',
		'4 0 obj << /Length 44 >> stream',
		'BT /F1 24 Tf 20 40 Td (Quittung) Tj ET',
		'endstream endobj',
		'5 0 obj << /Type /Font /Subtype /Type1 /BaseFont /Helvetica >> endobj',
		'trailer << /Root 1 0 R >>',
		'%%EOF'
	].join('\n')
);

test('shows thumbnails from the server and PDFs in the page', async ({ page }) => {
	await signIn(page);
	await serveGroup(page, rome, [dinner], { receipts: { [dinner.id]: [photo, scan] } });
	await page.route(`${receiptPath(dinner.id, photo.id)}/thumbnail`, (route) =>
		route.fulfill({ contentType: 'image/jpeg', body: PNG })
	);
	await page.route(receiptPath(dinner.id, scan.id), (route) =>
		route.fulfill({ contentType: 'application/pdf', body: PDF })
	);
	await page.goto(groupPath);

	await openFirstEntry(page);
	const dialog = page.getByRole('dialog', { name: 'Ausgabe bearbeiten' });
	await expect(receiptRows(page).first().locator('img')).toHaveAttribute(
		'src',
		`${receiptPath(dinner.id, photo.id)}/thumbnail`
	);
	await dialog.getByRole('button', { name: 'PDF · 1,2 MB', exact: true }).click();

	const viewer = page.getByRole('dialog', { name: 'PDF · 1,2 MB' });
	await expect(viewer.getByLabel('Seite 1 von 1')).toBeVisible();
	await expect(viewer.getByRole('alert')).toHaveCount(0);
	await expect(viewer.getByRole('link', { name: 'Herunterladen' })).toHaveAttribute(
		'href',
		receiptPath(dinner.id, scan.id)
	);
	await viewer.getByRole('button', { name: 'Schließen' }).click();
	await expect(viewer).toBeHidden();
	await expect(dialog).toBeVisible();
});

test('takes the limits the server tells', async ({ page }) => {
	await signIn(page);
	await serveGroup(page, rome, [dinner]);
	await page.route('/api/v1/receipt-limits', (route) =>
		route.fulfill({ json: { maxBytes: 2_000_000, maxPerExpense: 3 } })
	);
	await page.goto(groupPath);

	await openFirstEntry(page);
	await expect(page.getByRole('dialog')).toContainText('Fotos oder PDFs bis 2 MB.');
});
