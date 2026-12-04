import { defineConfig, devices } from '@playwright/test';

// End-to-end tests run in all three browser engines: Chromium, Gecko and WebKit
export default defineConfig({
	webServer: { command: 'pnpm run build && pnpm run preview', port: 4173 },
	use: { baseURL: 'http://localhost:4173' },
	testMatch: '**/*.e2e.{ts,js}',
	// In CI a test that fails once is retried and reported as flaky,
	// since four browsers share a few cores there; `test.only` fails.
	retries: process.env.CI ? 1 : 0,
	forbidOnly: !!process.env.CI,
	projects: [
		{ name: 'chromium', use: { ...devices['Desktop Chrome'] } },
		{ name: 'firefox', use: { ...devices['Desktop Firefox'] } },
		{ name: 'webkit', use: { ...devices['Desktop Safari'] } },
		{ name: 'mobile-webkit', use: { ...devices['iPhone 15'] } }
	]
});
