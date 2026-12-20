// What the settings tell about Schplitt: the versions a bug report needs
// and the licences of what the web app ships.

import { api, unwrap } from '#lib/api/client.js';

export const SOURCE_URL = 'https://github.com/schplitt-app/schplitt';
export const LICENSE_URL = `${SOURCE_URL}/blob/main/LICENSES/AGPL-3.0-or-later.txt`;

/** This build, e.g. `0.1.0 (1a2b3c4d5e6f)`; without the commit if it is unknown. */
export const WEB_VERSION = __APP_COMMIT__
	? `${__APP_VERSION__} (${__APP_COMMIT__})`
	: __APP_VERSION__;

/** Never keeps the settings from loading: `null` if the server doesn't tell. */
export async function fetchServerVersion(fetcher: typeof fetch = fetch): Promise<string | null> {
	try {
		return unwrap(await api(fetcher).GET('/api/v1/server-info')).version;
	} catch {
		return null;
	}
}

/** Most specific first: Edge, Opera and Samsung's browser also name Chrome, and Chrome Safari. */
const BROWSERS: [name: string, version: RegExp][] = [
	['Edge', /Edg(?:A|iOS)?\/(\d+)/],
	['Opera', /OPR\/(\d+)/],
	['Samsung Internet', /SamsungBrowser\/(\d+)/],
	['Firefox', /(?:Firefox|FxiOS)\/(\d+)/],
	['Chrome', /(?:Chrome|CriOS)\/(\d+)/],
	['Safari', /Version\/(\d+(?:\.\d+)?).* Safari\//]
];

/** iPads pretend to be Macs; Android also names Linux. */
const SYSTEMS: [name: string, pattern: RegExp][] = [
	['Android', /Android/],
	['iOS', /iPhone|iPad|iPod/],
	['Windows', /Windows/],
	['macOS', /Macintosh/],
	['ChromeOS', /CrOS/],
	['Linux', /Linux/]
];

/** The browser for people to read, e.g. `Firefox 140, Linux`; else what it calls itself. */
export function browserName(userAgent: string): string {
	const system = SYSTEMS.find(([, pattern]) => pattern.test(userAgent))?.[0];
	for (const [name, pattern] of BROWSERS) {
		const version = pattern.exec(userAgent)?.[1];
		if (version) return [`${name} ${version}`, system].filter(Boolean).join(', ');
	}
	return userAgent;
}

/**
 * The lines to paste into a bug report. English whatever the app's
 * language, for whoever reads it, and nothing about the user or the
 * server's address.
 */
export function report(server: string | null, userAgent: string): string {
	return [
		`Schplitt web: ${WEB_VERSION}`,
		`Server: ${server ?? 'unknown'}`,
		`Browser: ${browserName(userAgent)}`,
		`User agent: ${userAgent}`
	].join('\n');
}

/** A package the web app ships; the build lists them (scripts/licenses-plugin.js). */
export interface PackageLicense {
	name: string;
	version: string;
	/** The SPDX identifier, if the package names one. */
	license: string | null;
	text: string | null;
}

/** Fails without a list, as in development. */
export async function fetchLicenses(fetcher: typeof fetch = fetch): Promise<PackageLicense[]> {
	const response = await fetcher('/licenses.json');
	if (!response.ok) throw new Error(`licenses.json answered ${response.status}`);
	return response.json();
}
