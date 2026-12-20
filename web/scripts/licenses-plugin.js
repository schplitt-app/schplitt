// A Vite plugin that writes `licenses.json` next to the built app: every npm
// package whose code, styles or fonts the bundle contains, with its
// licence text, as most licences ask. The settings show it under "About".

import { existsSync, readdirSync, readFileSync, realpathSync } from 'node:fs';
import { dirname, join, resolve } from 'node:path';

/**
 * Packages that write code or styles into the app without being a module
 * of the bundle.
 */
const GENERATORS = ['tailwindcss', '@inlang/paraglide-js'];

/**
 * Packages whose dependencies only run while the app is built, such as
 * Svelte's parser.
 */
const BUILD_TOOLS = [...GENERATORS, 'svelte', '@sveltejs/kit'];

const LICENSE_FILE = /^(licen[cs]e|copying)([.-].*)?$/i;

/**
 * The directory of the package that `file` belongs to, or `null` for files
 * of the app itself.
 * @param {string} file
 */
export function packageDirectory(file) {
	const path = file.replace(/^\0+/, '').replace(/[?#].*$/, '');
	const match = /^.*\/node_modules\/(?:@[^/]+\/)?[^/]+/.exec(path);
	return match ? match[0] : null;
}

/** @param {string} directory */
function readManifest(directory) {
	return JSON.parse(readFileSync(join(directory, 'package.json'), 'utf8'));
}

/**
 * The package `name` as code in `directory` finds it, or `null` if it is
 * not installed.
 * @param {string} name
 * @param {string} directory
 */
function installed(name, directory) {
	for (let at = directory; ; at = dirname(at)) {
		const candidate = join(at, 'node_modules', name);
		if (existsSync(join(candidate, 'package.json'))) return realpathSync(candidate);
		if (at === dirname(at)) return null;
	}
}

/**
 * The packages with their dependencies. Some, such as d3-array, are
 * published with the code of theirs inside, which the bundle then shows
 * as their own.
 * @param {Iterable<string>} directories
 */
export function withDependencies(directories) {
	const found = new Set(directories);
	// A set also visits what is added on the way.
	for (const directory of found) {
		const { name, dependencies = {} } = readManifest(directory);
		if (BUILD_TOOLS.includes(name)) continue;
		for (const dependency of Object.keys(dependencies)) {
			const at = installed(dependency, directory);
			if (at) found.add(at);
		}
	}
	return found;
}

/** @param {string} directory */
function describe(directory) {
	const manifest = readManifest(directory);
	const file = readdirSync(directory).find((name) => LICENSE_FILE.test(name));
	return {
		name: /** @type {string} */ (manifest.name),
		version: /** @type {string} */ (manifest.version),
		license: typeof manifest.license === 'string' ? manifest.license : null,
		text: file ? readFileSync(join(directory, file), 'utf8').trim() : null
	};
}

/** @returns {import('vite').Plugin} */
export function licenses() {
	let root = '.';
	return {
		name: 'schplitt-licenses',
		apply: 'build',
		applyToEnvironment: (environment) => environment.name === 'client',
		configResolved(config) {
			root = config.root;
		},
		generateBundle(_, bundle) {
			const directories = new Set(
				GENERATORS.map((name) => realpathSync(join(root, 'node_modules', name)))
			);
			for (const output of Object.values(bundle)) {
				const files = output.type === 'chunk' ? output.moduleIds : output.originalFileNames;
				for (const file of files) {
					const directory = packageDirectory(resolve(root, file));
					if (directory) directories.add(realpathSync(directory));
				}
			}
			const found = new Map();
			for (const directory of withDependencies(directories)) {
				const entry = describe(directory);
				found.set(`${entry.name}@${entry.version}`, entry);
			}
			const list = [...found.values()].sort(
				(a, b) => a.name.localeCompare(b.name, 'en') || a.version.localeCompare(b.version, 'en')
			);
			this.emitFile({ type: 'asset', fileName: 'licenses.json', source: JSON.stringify(list) });
		}
	};
}
