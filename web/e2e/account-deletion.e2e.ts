import { expect, test } from '@playwright/test';

import { alice, problem, rome, signIn } from './fake-server.js';

// German is the base locale.
test.use({ locale: 'de-DE' });

test('deletes the account after typing the word', async ({ page }) => {
	let deleted = false;
	await signIn(page);
	await page.route('/api/v1/me', (route) => {
		if (route.request().method() === 'DELETE') {
			deleted = true;
			return route.fulfill({ json: { providerAccount: true } });
		}
		return deleted ? problem(route, 401) : route.fulfill({ json: alice });
	});
	await page.route('/api/v1/me/deletion', (route) =>
		route.fulfill({
			json: {
				deletedGroups: [{ id: rome.id, name: 'Rom' }],
				blockingGroups: [],
				providerAccount: true
			}
		})
	);
	await page.goto('/settings');

	await page.getByRole('button', { name: 'Konto löschen …' }).click();
	const dialog = page.getByRole('dialog');
	await expect(dialog.getByText('werden gelöscht: Rom.')).toBeVisible();
	await expect(dialog.getByText('Dein Anmeldekonto wird ebenfalls gelöscht.')).toBeVisible();
	const final = dialog.getByRole('button', { name: 'Konto endgültig löschen' });
	await expect(final).toBeDisabled();
	await dialog.getByLabel('Zum Bestätigen „LÖSCHEN“ eingeben').fill('löschen');
	await final.click();

	await expect(page.getByText('Dein Konto ist gelöscht.')).toBeVisible();
	await expect(page.getByRole('link', { name: 'Anmelden' })).toBeVisible();
	expect(deleted).toBe(true);
});

test('names the groups that need another admin first', async ({ page }) => {
	await signIn(page);
	await page.route('/api/v1/me/deletion', (route) =>
		route.fulfill({
			json: {
				deletedGroups: [],
				blockingGroups: [{ id: rome.id, name: 'Rom' }],
				providerAccount: false
			}
		})
	);
	await page.goto('/settings');

	await page.getByRole('button', { name: 'Konto löschen …' }).click();
	const dialog = page.getByRole('dialog');
	await expect(dialog.getByText('Du bist der einzige Admin dieser Gruppen.')).toBeVisible();
	await expect(dialog.getByRole('link', { name: 'Rom' })).toHaveAttribute(
		'href',
		`/groups/${rome.id}/members`
	);
	await expect(dialog.getByRole('button', { name: 'Konto endgültig löschen' })).toHaveCount(0);
});
