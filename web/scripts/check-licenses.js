// Fails when a dependency of the web app has a licence outside the allow
// list. The built app bundles packages from devDependencies too (Svelte,
// SvelteKit, Bits UI, the font), so all dependencies are checked, build
// tools included. What ships with the server must be compatible with the
// AGPL (ADR 0001). The Rust side is checked by cargo-deny with
// server/deny.toml.
//
// Usage: pnpm licenses list --json | node scripts/check-licenses.js

const allowed = new Set([
	'0BSD',
	'Apache-2.0',
	'Apache-2.0 WITH LLVM-exception',
	// minimatch: permissive, like MIT.
	'BlueOak-1.0.0',
	'BSD-2-Clause',
	'BSD-3-Clause',
	'CC0-1.0',
	'ISC',
	'MIT',
	// lightningcss, a build tool; file-level copyleft, compatible with the AGPL.
	'MPL-2.0',
	// The Bricolage Grotesque font, shipped as a font file.
	'OFL-1.1',
	// argparse, used by build tools only.
	'Python-2.0',
	'Unlicense'
]);

/** True when an SPDX expression like `(MIT OR CC0-1.0)` has an allowed choice. */
function isAllowed(expression) {
	return expression
		.replace(/^\((.*)\)$/, '$1')
		.split(' OR ')
		.some((choice) => allowed.has(choice.trim()));
}

let input = '';
for await (const chunk of process.stdin) input += chunk;
const byLicence = JSON.parse(input);

const rejected = Object.entries(byLicence).filter(([licence]) => !isAllowed(licence));
for (const [licence, packages] of rejected) {
	console.error(`${licence}: ${packages.map((p) => p.name).join(', ')}`);
}
if (rejected.length > 0) {
	console.error('Licences outside the allow list in web/scripts/check-licenses.js.');
	process.exit(1);
}
console.log(`${Object.keys(byLicence).length} licences, all allowed.`);
