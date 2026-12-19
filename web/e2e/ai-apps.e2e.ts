import { expect, test, type Page } from '@playwright/test';

import { problem, signIn } from './fake-server.js';

// German is the base locale.
test.use({ locale: 'de-DE' });

const METADATA = '/.well-known/oauth-protected-resource/mcp';
const SETTINGS = '/api/v1/me/ai';

async function serveEndpoint(page: Page) {
	await page.route(METADATA, (route) =>
		route.fulfill({
			json: {
				resource: 'https://schplitt.example/mcp',
				authorization_servers: ['https://auth.schplitt.example/realms/schplitt'],
				scopes_supported: ['schplitt:agent']
			}
		})
	);
}

const pendingApp = {
	id: '0193a6e0-0000-7000-8000-00000000a001',
	name: 'Claude',
	origin: 'claude.ai',
	status: 'pending',
	createdAt: '2026-12-12T10:00:00Z',
	lastUsedAt: null
};

test('shows the address for AI apps when the server offers it', async ({ page }) => {
	// Browsers in tests differ in clipboard permissions; record instead.
	await page.addInitScript(() => {
		Object.defineProperty(navigator, 'clipboard', {
			value: { writeText: async (text: string) => void (document.body.dataset.copied = text) }
		});
	});
	await signIn(page);
	await serveEndpoint(page);
	// A server before the AI settings.
	await page.route(SETTINGS, (route) => problem(route, 404));
	await page.goto('/settings#ai-apps');

	await expect(page.getByRole('heading', { name: 'KI-Apps', exact: true })).toBeVisible();
	await expect(page.getByLabel('Adresse für die KI-App')).toHaveValue(
		'https://schplitt.example/mcp'
	);
	await page.getByRole('button', { name: 'Kopieren', exact: true }).click();
	await expect(page.getByRole('button', { name: 'Kopiert' })).toBeVisible();
	await expect(page.locator('body')).toHaveAttribute('data-copied', 'https://schplitt.example/mcp');
});

test('leaves the section out when the server offers no MCP endpoint', async ({ page }) => {
	await signIn(page);
	await page.route(METADATA, (route) => route.fulfill({ status: 404, json: {} }));
	await page.goto('/settings#ai-apps');

	await expect(page.getByRole('link', { name: 'Zahlungsinfos' })).toBeVisible();
	await expect(page.getByRole('link', { name: 'KI-Apps' })).toHaveCount(0);
	await expect(page.getByRole('dialog')).toHaveCount(0);
});

test('lets the user allow an AI app that signed in', async ({ page }) => {
	await signIn(page);
	await serveEndpoint(page);
	let app = pendingApp;
	await page.route(SETTINGS, (route) =>
		route.fulfill({ json: { access: 'editOwn', apps: [app], keys: [], maxClients: 3 } })
	);
	let approved = false;
	await page.route(`${SETTINGS}/apps/${pendingApp.id}/approve`, (route) => {
		approved = true;
		app = { ...pendingApp, status: 'approved' };
		return route.fulfill({ json: app });
	});
	await page.goto('/settings#ai-apps');

	await expect(page.getByRole('heading', { name: 'Wartet auf dich' })).toBeVisible();
	await expect(page.getByText('Gehört zu claude.ai')).toBeVisible();
	await page.getByRole('button', { name: 'Claude (claude.ai) zulassen' }).click();

	await expect(page.getByRole('heading', { name: 'Deine KI-Apps' })).toBeVisible();
	await expect(page.getByText('Zugelassen', { exact: true })).toBeVisible();
	await expect(page.getByRole('heading', { name: 'Wartet auf dich' })).toBeHidden();
	expect(approved).toBe(true);

	// The card and the modal opened again show it too.
	await page.keyboard.press('Escape');
	const card = page.getByRole('link', { name: 'KI-Apps' });
	await expect(card).toContainText('Auch eigene Einträge ändern');
	await card.click();
	await expect(page.getByText('Zugelassen', { exact: true })).toBeVisible();
});

test('changes what the AI apps may do', async ({ page }) => {
	await signIn(page);
	await serveEndpoint(page);
	let access = 'editOwn';
	let sent: unknown;
	await page.route(SETTINGS, (route) => {
		if (route.request().method() === 'PATCH') {
			sent = route.request().postDataJSON();
			access = 'read';
		}
		return route.fulfill({ json: { access, apps: [], keys: [], maxClients: 3 } });
	});
	await page.goto('/settings#ai-apps');

	const slider = page.getByLabel('Was deine KI-Apps dürfen');
	await expect(slider).toHaveValue('3');
	await slider.fill('1');
	await expect.poll(() => sent).toEqual({ access: 'read' });
	await expect(slider).toHaveValue('1');
	await expect(slider).toHaveAttribute('aria-valuetext', 'Nur lesen');
});

test('creates a key and shows it once', async ({ page }) => {
	await signIn(page);
	await serveEndpoint(page);
	const key = {
		id: '0193a6e0-0000-7000-8000-00000000b001',
		name: 'Ollama',
		createdAt: '2026-12-12T10:00:00Z',
		expiresAt: '2027-01-11T10:00:00Z',
		lastUsedAt: null
	};
	let keys: (typeof key)[] = [];
	let sent: unknown;
	await page.route(SETTINGS, (route) =>
		route.fulfill({ json: { access: 'editOwn', apps: [], keys, maxClients: 3 } })
	);
	await page.route(`${SETTINGS}/keys`, (route) => {
		sent = route.request().postDataJSON();
		keys = [key];
		return route.fulfill({ status: 201, json: { key, token: 'schplitt_agent_secret' } });
	});
	await page.goto('/settings#ai-apps');

	await page.getByLabel('Name des Schlüssels').fill('Ollama');
	await page.getByLabel('Gültig (Tage)').fill('30');
	await page.getByRole('button', { name: 'Schlüssel erstellen' }).click();

	await expect(page.getByLabel('Schlüssel „Ollama“')).toHaveValue('schplitt_agent_secret');
	expect(sent).toEqual({ name: 'Ollama', days: 30 });
	await expect(page.getByRole('button', { name: 'Ollama widerrufen' })).toBeVisible();
});
