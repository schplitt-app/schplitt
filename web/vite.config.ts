import { paraglideVitePlugin } from '@inlang/paraglide-js';
import tailwindcss from '@tailwindcss/vite';
import { defineConfig } from 'vitest/config';
import { playwright } from '@vitest/browser-playwright';
import adapter from '@sveltejs/adapter-static';
import { sveltekit } from '@sveltejs/kit/vite';
import { execFileSync } from 'node:child_process';

import manifest from './package.json' with { type: 'json' };
import { licenses } from './scripts/licenses-plugin.js';

/** The commit this is built from: CI names it, else Git; `null` without either. */
function commit(): string | null {
	const named = process.env.GITHUB_SHA;
	if (named) return named.slice(0, 12);
	try {
		return execFileSync('git', ['rev-parse', '--short=12', 'HEAD'], {
			encoding: 'utf8',
			stdio: ['ignore', 'pipe', 'ignore']
		}).trim();
	} catch {
		return null;
	}
}

export default defineConfig({
	define: {
		__APP_VERSION__: JSON.stringify(manifest.version),
		__APP_COMMIT__: JSON.stringify(commit())
	},
	// In development the browser talks to Vite only; the API, including the
	// sign-in redirects and the session cookie, comes from the Rust server.
	server: {
		proxy: {
			'/api': 'http://localhost:8080',
			// The MCP endpoint for AI apps and its metadata (ADR 0012).
			'/mcp': 'http://localhost:8080',
			'/.well-known/oauth-protected-resource': 'http://localhost:8080'
		}
	},
	plugins: [
		licenses(),
		tailwindcss(),
		sveltekit({
			compilerOptions: {
				// Force runes mode for the project, except for libraries. Can be removed in svelte 6.
				runes: ({ filename }) =>
					filename.split(/[/\\]/).includes('node_modules') ? undefined : true
			},
			// SPA served by the Rust server; unknown paths fall back to index.html
			adapter: adapter({ fallback: 'index.html' })
		}),

		paraglideVitePlugin({
			project: './project.inlang',
			outdir: './src/lib/paraglide',
			emitTsDeclarations: true,
			// No server and no locale in the URL: choose on the client; custom-device
			// is the choice made in this browser, custom-fallback English
			// (features/appearance/language.ts)
			strategy: ['custom-device', 'preferredLanguage', 'custom-fallback', 'baseLocale']
		})
	],
	test: {
		expect: { requireAssertions: true },
		projects: [
			{
				extends: './vite.config.ts',
				test: {
					name: 'client',
					browser: {
						enabled: true,
						provider: playwright(),
						instances: [{ browser: 'chromium', headless: true }]
					},
					include: ['src/**/*.svelte.{test,spec}.{js,ts}'],
					exclude: ['src/lib/server/**']
				}
			},

			{
				extends: './vite.config.ts',
				test: {
					name: 'server',
					environment: 'node',
					include: ['src/**/*.{test,spec}.{js,ts}'],
					exclude: ['src/**/*.svelte.{test,spec}.{js,ts}']
				}
			}
		]
	}
});
