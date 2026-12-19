import { expect, test } from '@playwright/test';

import { alice, problem, settingsTopic, signIn } from './fake-server.js';

// German is the base locale.
test.use({ locale: 'de-DE' });

test('changes name and default currency', async ({ page }) => {
	let me = alice;
	let sent: unknown = null;
	await signIn(page);
	await page.route('/api/v1/me', (route) => {
		if (route.request().method() === 'PATCH') {
			sent = route.request().postDataJSON();
			me = { ...me, displayName: 'Ali', defaultCurrency: 'CHF' };
		}
		return route.fulfill({ json: me });
	});
	await page.goto('/settings#profile');

	await page.getByLabel('Name', { exact: true }).fill('  Ali ');
	await page.getByLabel('Standardwährung').selectOption('CHF');
	await page.getByRole('button', { name: 'Speichern', exact: true }).click();

	// Saved, a modal closes and the card shows what is set now.
	await expect(page.getByRole('dialog')).toBeHidden();
	await expect(page.getByRole('link', { name: 'Profil' })).toContainText('Ali · CHF');
	expect(sent).toEqual({ displayName: 'Ali', defaultCurrency: 'CHF' });
	// The account menu shows the new name.
	await expect(page.getByRole('button', { name: 'Konto von Ali' })).toBeVisible();
});

test('sends only what changed', async ({ page }) => {
	let sent: unknown = null;
	await signIn(page);
	await page.route('/api/v1/me', (route) => {
		if (route.request().method() === 'PATCH') sent = route.request().postDataJSON();
		return route.fulfill({ json: sent ? { ...alice, defaultCurrency: 'JPY' } : alice });
	});
	await page.goto('/settings#profile');

	await page.getByLabel('Standardwährung').selectOption('JPY');
	await page.getByRole('button', { name: 'Speichern', exact: true }).click();
	await expect(page.getByRole('dialog')).toBeHidden();
	expect(sent).toEqual({ defaultCurrency: 'JPY' });
});

test('refuses an empty name without asking the server', async ({ page }) => {
	let patched = false;
	await signIn(page);
	await page.route('/api/v1/me', (route) => {
		if (route.request().method() === 'PATCH') patched = true;
		return route.fulfill({ json: alice });
	});
	await page.goto('/settings#profile');

	await page.getByLabel('Name', { exact: true }).fill('   ');
	await page.getByRole('button', { name: 'Speichern', exact: true }).click();
	await expect(page.getByText('Der Name braucht 1 bis 100 Zeichen.')).toBeVisible();
	expect(patched).toBe(false);
});

test('shows why saving failed', async ({ page }) => {
	await signIn(page);
	await page.route('/api/v1/me', (route) =>
		route.request().method() === 'PATCH' ? problem(route, 500) : route.fulfill({ json: alice })
	);
	await page.goto('/settings#profile');

	await page.getByLabel('Name', { exact: true }).fill('Ali');
	await page.getByRole('button', { name: 'Speichern', exact: true }).click();
	await expect(page.getByRole('alert')).toContainText('Fehler');
});

test('remembers the chosen appearance and colour', async ({ page }) => {
	await signIn(page);
	await page.goto('/settings#appearance');

	await page.getByRole('radio', { name: 'Dunkel' }).check();
	await page.getByRole('radio', { name: 'Ozean' }).check();
	await expect(page.locator('html')).toHaveClass(/\bdark\b/);
	await expect(page.locator('html')).toHaveAttribute('data-accent', 'ocean');

	await page.reload();
	await expect(page.locator('html')).toHaveClass(/\bdark\b/);
	await expect(page.locator('html')).toHaveAttribute('data-accent', 'ocean');
	await expect(page.getByRole('radio', { name: 'Ozean' })).toBeChecked();

	await page.getByRole('radio', { name: 'Jade' }).check();
	await expect(page.locator('html')).not.toHaveAttribute('data-accent');
});

test('switches the language and back to the browser’s', async ({ page }) => {
	await signIn(page);
	await page.goto('/settings#appearance');
	await expect(page.getByRole('radio', { name: 'Automatisch (wie der Browser)' })).toBeChecked();

	// Choosing reloads the page.
	await page.getByRole('radio', { name: 'English' }).click();
	await expect(settingsTopic(page, 'Appearance')).toBeVisible();
	await expect(page.locator('html')).toHaveAttribute('lang', 'en');

	await page.getByRole('radio', { name: 'Automatic (as the browser)' }).click();
	await expect(settingsTopic(page, 'Darstellung')).toBeVisible();
	await expect(page.locator('html')).toHaveAttribute('lang', 'de');
});

test('opens each topic in a modal, which the back button closes', async ({ page }) => {
	await page.setViewportSize({ width: 1023, height: 800 });
	await signIn(page);
	await page.goto('/settings');
	const card = page.getByRole('link', { name: 'Darstellung' });
	const dialog = page.getByRole('dialog', { name: 'Darstellung' });
	await expect(card).toContainText('Wie das System · Jade');

	await card.click();
	await expect(page).toHaveURL('/settings#appearance');
	await expect(dialog).toBeVisible();
	await page.goBack();
	await expect(dialog).toBeHidden();
	await expect(page).toHaveURL('/settings');

	// Closed by its button, it leaves nothing behind in the history.
	const entries = await page.evaluate(() => history.length);
	await card.click();
	await dialog.getByRole('button', { name: 'Schließen' }).click();
	await expect(dialog).toBeHidden();
	await expect(page).toHaveURL('/settings');
	await card.click();
	// The focus moves in a frame later; before that, Escape can get lost.
	await expect(dialog.getByRole('button', { name: 'Schließen' })).toBeFocused();
	await page.keyboard.press('Escape');
	await expect(dialog).toBeHidden();
	await expect(page).toHaveURL('/settings');
	expect(await page.evaluate(() => history.length)).toBe(entries);
});

test('drops what was typed when the modal closes without saving', async ({ page }) => {
	await page.setViewportSize({ width: 1023, height: 800 });
	await signIn(page);
	await page.goto('/settings#profile');
	await page.getByLabel('Name', { exact: true }).fill('Ali');
	await page.getByRole('button', { name: 'Abbrechen' }).click();
	await expect(page.getByRole('dialog')).toBeHidden();
	await expect(page).toHaveURL('/settings');
	await page.getByRole('link', { name: 'Profil' }).click();
	await expect(page.getByLabel('Name', { exact: true })).toHaveValue('Alice');
});

test.describe('on a wide screen', () => {
	// The narrowest width with the groups on the left.
	test.use({ viewport: { width: 1024, height: 800 } });

	test('shows the topics next to the cards', async ({ page }) => {
		await signIn(page);
		await page.goto('/settings');
		const profile = page.getByRole('region', { name: 'Profil' });
		const appearance = page.getByRole('region', { name: 'Darstellung' });
		const card = page.getByRole('link', { name: 'Darstellung' });

		// The first topic, until another is chosen.
		await expect(profile).toBeVisible();
		await expect(page.getByRole('link', { name: 'Profil' })).toHaveAttribute(
			'aria-current',
			'true'
		);

		const entries = await page.evaluate(() => history.length);
		await card.click();
		await expect(appearance).toBeVisible();
		await expect(profile).toBeHidden();
		await expect(page.getByRole('dialog')).toHaveCount(0);
		await expect(card).toHaveAttribute('aria-current', 'true');
		await expect(page).toHaveURL('/settings#appearance');
		// Back leads out of the settings, not through the topics.
		expect(await page.evaluate(() => history.length)).toBe(entries);

		// Made narrower, the open topic is a modal; closed, only cards are left.
		await page.setViewportSize({ width: 1023, height: 800 });
		const dialog = page.getByRole('dialog', { name: 'Darstellung' });
		await expect(dialog).toBeVisible();
		await dialog.getByRole('button', { name: 'Schließen' }).click();
		await expect(dialog).toBeHidden();
		await expect(page).toHaveURL('/settings');
	});

	test('keeps the form open after saving or cancelling', async ({ page }) => {
		await signIn(page);
		let user = alice;
		await page.route('/api/v1/me', (route) => {
			if (route.request().method() === 'PATCH') user = { ...alice, displayName: 'Ali' };
			return route.fulfill({ json: user });
		});
		await page.goto('/settings');
		const profile = page.getByRole('region', { name: 'Profil' });
		const name = profile.getByLabel('Name', { exact: true });

		await name.fill('Ali');
		await profile.getByRole('button', { name: 'Abbrechen' }).click();
		await expect(name).toHaveValue('Alice');
		await expect(profile.getByRole('heading', { name: 'Profil' })).toBeFocused();

		await name.fill('Ali');
		await profile.getByRole('button', { name: 'Speichern', exact: true }).click();
		await expect(profile.getByText('Gespeichert')).toBeVisible();
		await expect(name).toHaveValue('Ali');
		await expect(page.getByRole('link', { name: 'Profil' })).toContainText('Ali · EUR');
	});
});
