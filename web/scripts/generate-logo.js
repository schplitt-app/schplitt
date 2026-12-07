// Generates Schplitt's mark (docs/brand/README.md) for the web app, the
// Flutter app, Android and the Keycloak theme from one geometry, so all of
// them show the same shape. Run it after changing the geometry below:
//
//   pnpm logo:generate
//
// The mark: a coin split along a slanted axis into two halves shifted
// against each other; an S knocked out of the coin, cut along the same
// axis, so the gap doubles as the stroke of a dollar sign. The second
// half is lighter (SHARE_OPACITY). Masks are not used: Android vector
// drawables have none, so the S is a polygon cut out with the even-odd
// rule. PNGs are rendered with Playwright's Chromium.

import { mkdir, readFile, writeFile } from 'node:fs/promises';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';

import { chromium } from '@playwright/test';

const root = join(dirname(fileURLToPath(import.meta.url)), '..', '..');

// Geometry in a 64 × 64 box centred on (32, 32).
const CENTRE = 32;
const RADIUS = 26;
const GAP = 6; // between the halves, across the axis
const SHIFT = 3; // each half along the axis
const ANGLE = -24; // of the axis, degrees from vertical (SVG sense)
const S_SCALE = 0.6;
const S_STROKE = 10; // before scaling
// The S's centre line, three cubic Béziers in an unscaled 64 box.
const S_CURVES = [
	[
		[46, 17],
		[43, 9],
		[19, 8],
		[18, 19]
	],
	[
		[18, 19],
		[17, 30],
		[46, 32],
		[46, 45]
	],
	[
		[46, 45],
		[46, 56],
		[20, 55],
		[17, 47]
	]
];
export const SHARE_OPACITY = 0.55;
// Default primary colour (jade, web/src/app.css): wherever the mark cannot
// know the colour someone picked (favicon, launcher, Keycloak).
const JADE = '#1f6f5c';
const JADE_DARK = '#5cc3a4';

const STEPS = 48;

function bezier([p0, p1, p2, p3], t) {
	const u = 1 - t;
	const point = [0, 1].map(
		(i) => u * u * u * p0[i] + 3 * u * u * t * p1[i] + 3 * u * t * t * p2[i] + t * t * t * p3[i]
	);
	const tangent = [0, 1].map(
		(i) => 3 * u * u * (p1[i] - p0[i]) + 6 * u * t * (p2[i] - p1[i]) + 3 * t * t * (p3[i] - p2[i])
	);
	return { point, tangent };
}

// The stroked S as one polygon with butt ends.
function sOutline() {
	const left = [];
	const right = [];
	S_CURVES.forEach((curve, index) => {
		for (let step = index === 0 ? 0 : 1; step <= STEPS; step++) {
			const { point, tangent } = bezier(curve, step / STEPS);
			const length = Math.hypot(tangent[0], tangent[1]);
			const normal = [-tangent[1] / length, tangent[0] / length];
			const half = S_STROKE / 2;
			left.push([point[0] + normal[0] * half, point[1] + normal[1] * half]);
			right.push([point[0] - normal[0] * half, point[1] - normal[1] * half]);
		}
	});
	return [...left, ...right.reverse()].map(([x, y]) => [
		CENTRE + (x - CENTRE) * S_SCALE,
		CENTRE + (y - CENTRE) * S_SCALE
	]);
}

// Sutherland–Hodgman against the vertical line x = edge; keeps the side
// `keep` says (-1: left of it, 1: right of it).
function clip(polygon, edge, keep) {
	const inside = ([x]) => (x - edge) * keep >= 0;
	const out = [];
	polygon.forEach((current, index) => {
		const previous = polygon[(index + polygon.length - 1) % polygon.length];
		const crossing = () => {
			const t = (edge - previous[0]) / (current[0] - previous[0]);
			return [edge, previous[1] + t * (current[1] - previous[1])];
		};
		if (inside(current)) {
			if (!inside(previous)) out.push(crossing());
			out.push(current);
		} else if (inside(previous)) {
			out.push(crossing());
		}
	});
	return out;
}

function place([x, y], shift) {
	const radians = (ANGLE * Math.PI) / 180;
	const dx = x - CENTRE;
	const dy = y + shift - CENTRE;
	return [
		CENTRE + dx * Math.cos(radians) - dy * Math.sin(radians),
		CENTRE + dx * Math.sin(radians) + dy * Math.cos(radians)
	];
}

const round = (n) => Math.round(n * 100) / 100;
const pt = (p) => p.map(round);

// Each half: a half disc (start and end of its arc, sweep) and the part of
// the S on it.
function halves() {
	const outline = sOutline();
	return [
		{ chord: CENTRE - GAP / 2, side: -1, shift: -SHIFT, sweep: 0 },
		{ chord: CENTRE + GAP / 2, side: 1, shift: SHIFT, sweep: 1 }
	].map(({ chord, side, shift, sweep }) => ({
		start: pt(place([chord, CENTRE - RADIUS], shift)),
		end: pt(place([chord, CENTRE + RADIUS], shift)),
		sweep,
		hole: clip(outline, chord, side).map((p) => pt(place(p, shift)))
	}));
}

const svgPath = ({ start, end, sweep, hole }) =>
	`M${start.join(' ')}A${RADIUS} ${RADIUS} 0 0 ${sweep} ${end.join(' ')}Z` +
	`M${hole.map((p) => p.join(' ')).join('L')}Z`;

const [full, share] = halves();
const paths = { full: svgPath(full), share: svgPath(share) };

function svg({ colour, darkColour, shareOpacity = SHARE_OPACITY }) {
	const style = darkColour
		? `<style>path{fill:${colour}}@media (prefers-color-scheme:dark){path{fill:${darkColour}}}</style>`
		: '';
	const fill = darkColour ? '' : ` fill="${colour}"`;
	return (
		`<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 64 64">${style}` +
		`<path fill-rule="evenodd"${fill} d="${paths.full}"/>` +
		`<path fill-rule="evenodd"${fill} fill-opacity="${shareOpacity}" d="${paths.share}"/></svg>\n`
	);
}

function vector({ size, viewport, scale, colour, shareAlpha, comment }) {
	const offset = round(viewport / 2 - CENTRE * scale);
	const path = (d, alpha) =>
		`        <path\n            android:fillColor="${colour}"\n` +
		(alpha === 1 ? '' : `            android:fillAlpha="${alpha}"\n`) +
		`            android:fillType="evenOdd"\n            android:pathData="${d}" />\n`;
	return (
		`<?xml version="1.0" encoding="utf-8"?>\n<!-- ${comment}\n     Generated by web/scripts/generate-logo.js. -->\n` +
		`<vector xmlns:android="http://schemas.android.com/apk/res/android"\n` +
		`    android:width="${size}dp"\n    android:height="${size}dp"\n` +
		`    android:viewportWidth="${viewport}"\n    android:viewportHeight="${viewport}">\n` +
		`    <group\n        android:translateX="${offset}"\n        android:translateY="${offset}"\n` +
		`        android:scaleX="${scale}"\n        android:scaleY="${scale}">\n` +
		path(paths.full, 1) +
		path(paths.share, shareAlpha) +
		`    </group>\n</vector>\n`
	);
}

function dart() {
	// Four points a line; dart format would put every number on its own.
	const points = (list) => {
		const lines = [];
		for (let i = 0; i < list.length; i += 4) {
			lines.push(
				'    ' +
					list
						.slice(i, i + 4)
						.map(([x, y]) => `${x}, ${y},`)
						.join(' ')
			);
		}
		return `\n    // dart format off\n${lines.join('\n')}\n    // dart format on\n  `;
	};
	const half = (name, { start, end, sweep, hole }) =>
		`const ${name} = MarkHalf(\n  start: Offset(${start.join(', ')}),\n  end: Offset(${end.join(', ')}),\n` +
		`  clockwise: ${sweep === 1},\n  hole: [${points(hole)}],\n);\n`;
	return (
		`// Generated by web/scripts/generate-logo.js; do not edit.\n\n` +
		`import 'dart:ui';\n\n` +
		`/// One half of the mark: a half disc from [start] to [end] and the part\n` +
		`/// of the S cut out of it, as x, y pairs.\nclass MarkHalf {\n` +
		`  const MarkHalf({\n    required this.start,\n    required this.end,\n` +
		`    required this.clockwise,\n    required this.hole,\n  });\n\n` +
		`  final Offset start;\n  final Offset end;\n  final bool clockwise;\n  final List<double> hole;\n}\n\n` +
		`const markRadius = ${RADIUS}.0;\nconst markShareOpacity = ${SHARE_OPACITY};\n\n` +
		half('markFull', full) +
		'\n' +
		half('markShare', share)
	);
}

function typescript() {
	return (
		`// Generated by scripts/generate-logo.js; do not edit.\n\n` +
		`export const MARK_FULL = '${paths.full}';\n\n` +
		`export const MARK_SHARE = '${paths.share}';\n\n` +
		`export const MARK_SHARE_OPACITY = ${SHARE_OPACITY};\n`
	);
}

// A PNG, optionally on a jade disc, through Chromium.
async function png(page, size, { disc }) {
	const mark = disc
		? `<div style="width:${size}px;height:${size}px;border-radius:50%;background:${JADE};display:grid;place-items:center">` +
			svg({ colour: '#ffffff', shareOpacity: 0.6 }).replace(
				'<svg ',
				`<svg width="${Math.round(size * 0.66)}" height="${Math.round(size * 0.66)}" `
			) +
			'</div>'
		: svg({ colour: JADE }).replace('<svg ', `<svg width="${size}" height="${size}" `);
	await page.setContent(
		`<body style="margin:0;background:transparent"><div id="m" style="display:inline-block;line-height:0">${mark}</div></body>`
	);
	return page.locator('#m').screenshot({ omitBackground: true });
}

// The mark in white with the lighter share, as on the launcher icon.
const whiteMark = (size) =>
	svg({ colour: '#ffffff', shareOpacity: 0.6 }).replace(
		'<svg ',
		`<svg width="${size}" height="${size}" `
	);

// Google Play's app icon: a full-bleed square, as Play rounds the corners
// itself; the mark a little larger than in the adaptive icon's safe zone.
async function storeIcon(page) {
	await page.setViewportSize({ width: 512, height: 512 });
	await page.setContent(
		`<body style="margin:0"><div id="m" style="width:512px;height:512px;background:${JADE};` +
			`display:grid;place-items:center">${whiteMark(304)}</div></body>`
	);
	return page.locator('#m').screenshot();
}

// Google Play's feature graphic (1024 × 500): the mark and the name as in
// the apps, a short line below, and the mark once more, faint and cut off.
async function featureGraphic(page, font, tagline) {
	await page.setViewportSize({ width: 1024, height: 500 });
	await page.setContent(
		`<style>@font-face{font-family:Bricolage;font-stretch:75% 100%;font-weight:200 800;` +
			`src:url(data:font/woff2;base64,${font.toString('base64')}) format('woff2')}` +
			`body{margin:0}#m{position:relative;overflow:hidden;width:1024px;height:500px;` +
			`background:${JADE};font-family:Bricolage;color:#fff}` +
			`.ghost{position:absolute;right:-150px;top:-90px;opacity:.08}` +
			`.content{position:absolute;left:96px;top:0;bottom:0;display:flex;flex-direction:column;justify-content:center;gap:22px}` +
			`.name{display:flex;align-items:center;gap:28px;font-size:136px;font-weight:800;` +
			`font-stretch:75%;letter-spacing:-0.025em;line-height:1}` +
			`.tagline{font-size:42px;font-weight:500;color:#e2f0eb;padding-left:4px}</style>` +
			`<div id="m"><div class="ghost">${whiteMark(680)}</div><div class="content">` +
			`<div class="name">${whiteMark(132)}<span>Schplitt</span></div>` +
			`<div class="tagline">${tagline}</div></div></div>`
	);
	await page.evaluate(() => document.fonts.ready);
	return page.locator('#m').screenshot();
}

// An .ico holding PNGs (Windows Vista and every browser read those).
function ico(images) {
	const header = Buffer.alloc(6 + 16 * images.length);
	header.writeUInt16LE(0, 0);
	header.writeUInt16LE(1, 2);
	header.writeUInt16LE(images.length, 4);
	let offset = header.length;
	images.forEach(({ size, data }, index) => {
		const entry = 6 + 16 * index;
		header.writeUInt8(size >= 256 ? 0 : size, entry);
		header.writeUInt8(size >= 256 ? 0 : size, entry + 1);
		header.writeUInt16LE(1, entry + 4);
		header.writeUInt16LE(32, entry + 6);
		header.writeUInt32LE(data.length, entry + 8);
		header.writeUInt32LE(offset, entry + 12);
		offset += data.length;
	});
	return Buffer.concat([header, ...images.map(({ data }) => data)]);
}

async function write(path, content) {
	const target = join(root, path);
	await mkdir(dirname(target), { recursive: true });
	await writeFile(target, content);
	console.log(`wrote ${path}`);
}

const res = 'app/android/app/src/main/res';
await write('docs/brand/mark.svg', svg({ colour: JADE }));
await write('web/src/lib/assets/favicon.svg', svg({ colour: JADE, darkColour: JADE_DARK }));
await write('web/src/lib/features/brand/mark.ts', typescript());
await write('app/lib/core/brand/mark_geometry.dart', dart());
await write(
	'deploy/examples/keycloak/themes/schplitt/login/resources/img/mark.svg',
	svg({ colour: JADE })
);
await write(
	'deploy/examples/keycloak/themes/schplitt/login/resources/img/mark-dark.svg',
	svg({ colour: JADE_DARK })
);
await write(
	`${res}/drawable/ic_launcher_foreground.xml`,
	vector({
		size: 108,
		viewport: 108,
		scale: 0.9,
		colour: '#FFFFFFFF',
		shareAlpha: 0.6,
		comment: 'The mark on the launcher icon, inside the 66 dp safe zone.'
	})
);
await write(
	`${res}/drawable/ic_launcher_monochrome.xml`,
	vector({
		size: 108,
		viewport: 108,
		scale: 0.9,
		colour: '#FFFFFFFF',
		shareAlpha: SHARE_OPACITY,
		comment: 'The mark for themed icons (Android 13); Android tints it.'
	})
);
await write(
	`${res}/drawable/ic_notification.xml`,
	vector({
		size: 24,
		viewport: 64,
		scale: 1,
		colour: '#FFFFFFFF',
		shareAlpha: SHARE_OPACITY,
		comment: 'The mark in the status bar; Android draws it in one colour.'
	})
);

const browser = await chromium.launch();
try {
	const page = await browser.newPage({ deviceScaleFactor: 1 });
	const densities = { mdpi: 48, hdpi: 72, xhdpi: 96, xxhdpi: 144, xxxhdpi: 192 };
	for (const [density, size] of Object.entries(densities)) {
		await write(`${res}/mipmap-${density}/ic_launcher.png`, await png(page, size, { disc: true }));
	}
	await write('web/src/lib/assets/apple-touch-icon.png', await png(page, 180, { disc: true }));
	// Mail clients show no SVG; twice the size the e-mail frame shows.
	await write(
		'deploy/examples/keycloak/themes/schplitt/email/resources/img/mark.png',
		await png(page, 96, { disc: false })
	);
	await write(
		'deploy/examples/keycloak/themes/schplitt/login/resources/img/favicon.ico',
		ico([
			{ size: 16, data: await png(page, 16, { disc: false }) },
			{ size: 32, data: await png(page, 32, { disc: false }) },
			{ size: 48, data: await png(page, 48, { disc: false }) }
		])
	);
	// Store listing images, in fastlane's layout (F-Droid reads it too).
	const font = await readFile(
		join(
			root,
			'web/node_modules/@fontsource-variable/bricolage-grotesque/files/bricolage-grotesque-latin-wdth-normal.woff2'
		)
	);
	const taglines = {
		'de-DE': 'Ausgaben teilen. Fair abrechnen.',
		'en-US': 'Split expenses. Settle up fairly.'
	};
	const icon = await storeIcon(page);
	for (const [locale, tagline] of Object.entries(taglines)) {
		const images = `app/fastlane/metadata/android/${locale}/images`;
		await write(`${images}/icon.png`, icon);
		await write(`${images}/featureGraphic.png`, await featureGraphic(page, font, tagline));
	}
} finally {
	await browser.close();
}
