import { expect, test } from '@playwright/test';

import { alice, signIn } from './fake-server.js';

// German is the base locale. Routes registered after signIn() win over its.
test.use({ locale: 'de-DE' });

const bob = {
	id: '00000000-0000-7000-8000-000000000002',
	displayName: 'Bob',
	email: 'bob@example.com',
	registeredAt: '2026-12-05T09:00:00Z'
};

test('a waiting account sees only that it waits', async ({ page }) => {
	await signIn(page, { ...alice, approved: false });
	await page.goto('/');

	await expect(page.getByRole('heading', { name: 'Dein Konto wartet auf Freigabe' })).toBeVisible();
	await expect(page.getByRole('button', { name: 'Erneut prüfen' })).toBeVisible();
	await expect(page.getByRole('button', { name: 'Abmelden' })).toBeVisible();
	await expect(page.getByText('Rom 2027')).toHaveCount(0);
});

test('checking again lets an approved account in', async ({ page }) => {
	let approved = false;
	await signIn(page);
	await page.route('/api/v1/groups', (route) => route.fulfill({ json: [] }));
	await page.route('/api/v1/me', (route) => route.fulfill({ json: { ...alice, approved } }));
	await page.goto('/');
	await expect(page.getByRole('heading', { name: 'Dein Konto wartet auf Freigabe' })).toBeVisible();

	approved = true;
	await page.getByRole('button', { name: 'Erneut prüfen' }).click();

	await expect(page.getByRole('button', { name: 'Konto von Alice' })).toBeVisible();
});

test('admins approve and decline waiting accounts', async ({ page }) => {
	let waiting = [
		bob,
		{
			...bob,
			id: '00000000-0000-7000-8000-000000000003',
			displayName: 'Eve',
			email: 'eve@example.com'
		}
	];
	const reviewed: string[] = [];
	await signIn(page, { ...alice, admin: true });
	await page.route('/api/v1/groups', (route) => route.fulfill({ json: [] }));
	await page.route('/api/v1/admin/accounts/pending', (route) => route.fulfill({ json: waiting }));
	await page.route('/api/v1/admin/accounts/*/*', (route) => {
		const [, , , , , id, action] = new URL(route.request().url()).pathname.split('/');
		reviewed.push(`${action} ${id}`);
		waiting = waiting.filter((account) => account.id !== id);
		return route.fulfill({ status: 204 });
	});

	await page.goto('/');
	await page.getByRole('button', { name: 'Konto von Alice' }).click();
	await page.getByRole('menuitem', { name: 'Konten freigeben' }).click();
	await expect(page.getByRole('heading', { name: 'Konten freigeben' })).toBeVisible();
	await expect(page.getByText(/bob@example\.com/)).toBeVisible();

	await page
		.getByRole('listitem')
		.filter({ hasText: 'Bob' })
		.getByRole('button', { name: 'Freigeben' })
		.click();
	await expect(page.getByRole('status')).toHaveText('Bob ist freigeschaltet.');

	await page
		.getByRole('listitem')
		.filter({ hasText: 'Eve' })
		.getByRole('button', { name: 'Ablehnen' })
		.click();
	await page.getByRole('alertdialog').getByRole('button', { name: 'Ablehnen' }).click();
	await expect(page.getByRole('status')).toHaveText('Eve ist abgelehnt, das Konto ist gelöscht.');
	await expect(page.getByText('Niemand wartet.')).toBeVisible();

	expect(reviewed).toEqual([`approve ${bob.id}`, 'reject 00000000-0000-7000-8000-000000000003']);
});

test('others see no menu entry for approving accounts', async ({ page }) => {
	await signIn(page);
	await page.route('/api/v1/groups', (route) => route.fulfill({ json: [] }));
	await page.goto('/');
	await page.getByRole('button', { name: 'Konto von Alice' }).click();
	await expect(page.getByRole('menuitem', { name: 'Profil und Einstellungen' })).toBeVisible();
	await expect(page.getByRole('menuitem', { name: 'Konten freigeben' })).toHaveCount(0);
});
