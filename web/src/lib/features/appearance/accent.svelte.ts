// The primary colour, from a fixed palette shared with the app (ADR 0004).
// The choice stays in this browser; app.css reads it from
// <html data-accent>, and app.html applies it before the first paint (keep
// the key in step). Jade is the default and needs no attribute.

import { DeviceSetting } from './device-setting.svelte.js';

export type Accent = 'jade' | 'ocean' | 'indigo' | 'plum' | 'rust' | 'ochre' | 'slate';

export const ACCENTS: readonly Accent[] = [
	'jade',
	'ocean',
	'indigo',
	'plum',
	'rust',
	'ochre',
	'slate'
];

export const accent = new DeviceSetting<Accent>('schplitt-accent', ACCENTS, 'jade', (value) => {
	const root = document.documentElement;
	if (value === 'jade') {
		delete root.dataset.accent;
	} else {
		root.dataset.accent = value;
	}
});
