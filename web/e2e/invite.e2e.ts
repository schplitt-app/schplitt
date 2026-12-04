import { expect, test } from '@playwright/test';

import { problem, rome, serveGroup, signIn } from './fake-server.js';

test.use({ locale: 'de-DE' });

const preview = {
	groupName: 'Rom 2027',
	memberCount: 4,
	invitedBy: 'Alice',
	placeholderName: null,
	expiresAt: '2099-11-15T10:00:00Z'
};

test('shows where the invite leads and keeps it while the user signs in', async ({ page }) => {
	await signIn(page, null);
	const tokens: string[] = [];
	await page.route('/api/v1/invites/preview', (route) => {
		tokens.push(route.request().postDataJSON().token);
		return route.fulfill({ json: preview });
	});
	await page.goto('/invite#secret-token');

	await expect(page.getByText('Alice lädt dich ein in')).toBeVisible();
	await expect(page.getByRole('heading', { level: 1, name: 'Rom 2027' })).toBeVisible();
	await expect(page.getByText('4 Mitglieder')).toBeVisible();
	// The token leaves the address bar and never goes into a URL.
	await expect(page).toHaveURL('/invite');
	await expect(page.getByRole('link', { name: 'Anmelden und beitreten' })).toHaveAttribute(
		'href',
		'/api/v1/auth/login?return_to=%2Finvite'
	);
	expect(tokens).toEqual(['secret-token']);
	// The app gets the server's address along (ADR 0004).
	await expect(page.getByRole('link', { name: 'In der App öffnen' })).toHaveAttribute(
		'href',
		/^schplitt:\/\/invite\?server=http%3A%2F%2F[^#]+#secret-token$/
	);

	// Back from the identity provider, without the fragment.
	await signIn(page);
	await page.reload();
	await expect(page.getByRole('button', { name: 'Beitreten' })).toBeVisible();
	expect(tokens).toEqual(['secret-token', 'secret-token']);
});

test('joins the group and opens it', async ({ page }) => {
	await signIn(page);
	await serveGroup(page, rome);
	await page.route('/api/v1/invites/preview', (route) =>
		route.fulfill({ json: { ...preview, placeholderName: 'Carla' } })
	);
	let accepted: unknown;
	await page.route('/api/v1/invites/accept', (route) => {
		accepted = route.request().postDataJSON();
		return route.fulfill({ json: { groupId: rome.id, memberId: rome.me, joined: true } });
	});
	await page.goto('/invite#personal');

	await expect(page.getByText('Du trittst als Carla bei')).toBeVisible();
	await page.getByRole('button', { name: 'Beitreten' }).click();
	await expect(page).toHaveURL(`/groups/${rome.id}`);
	expect(accepted).toEqual({ token: 'personal' });

	// The token is used up in this tab.
	await page.goto('/invite');
	await expect(page.getByRole('heading', { name: 'Dieser Link funktioniert nicht' })).toBeVisible();
});

test('explains a link that no longer works', async ({ page }) => {
	await signIn(page);
	await page.route('/api/v1/invites/preview', (route) => problem(route, 404, 'invalid_invite'));
	await page.goto('/invite#old');
	await expect(page.getByRole('heading', { name: 'Dieser Link funktioniert nicht' })).toBeVisible();
	await expect(page.getByText('abgelaufen, aufgebraucht oder widerrufen')).toBeVisible();
});

test('says why a former member cannot take over a placeholder', async ({ page }) => {
	await signIn(page);
	await page.route('/api/v1/invites/preview', (route) =>
		route.fulfill({ json: { ...preview, placeholderName: 'Carla' } })
	);
	await page.route('/api/v1/invites/accept', (route) => problem(route, 409, 'already_member'));
	await page.goto('/invite#personal');

	await page.getByRole('button', { name: 'Beitreten' }).click();
	await expect(
		page.getByRole('heading', { name: 'Du kannst diese Einladung nicht annehmen' })
	).toBeVisible();
	await expect(page.getByText('schon Mitglied dieser Gruppe')).toBeVisible();
	await expect(page.getByRole('button', { name: 'Beitreten' })).toHaveCount(0);
	await expect(page.getByRole('link', { name: 'Zu deinen Gruppen' })).toBeVisible();
});

test('follows a second link opened in the same tab', async ({ page }) => {
	await signIn(page);
	await page.route('/api/v1/invites/preview', (route) => {
		const token = route.request().postDataJSON().token;
		return route.fulfill({
			json: { ...preview, groupName: token === 'first' ? 'Rom 2027' : 'WG' }
		});
	});
	let accepted: unknown;
	await page.route('/api/v1/invites/accept', (route) => {
		accepted = route.request().postDataJSON();
		return problem(route, 404, 'invalid_invite');
	});
	await page.goto('/invite#first');
	await expect(page.getByRole('heading', { level: 1, name: 'Rom 2027' })).toBeVisible();

	await page.goto('/invite#second');
	await expect(page.getByRole('heading', { level: 1, name: 'WG' })).toBeVisible();
	await expect(page).toHaveURL('/invite');
	await page.getByRole('button', { name: 'Beitreten' }).click();
	await expect.poll(() => accepted).toEqual({ token: 'second' });
});
