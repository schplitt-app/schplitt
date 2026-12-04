// Light or dark: the system's choice unless the user picked one. The
// choice stays in this browser; app.css reads it from <html class>, and
// app.html applies it before the first paint (keep the key in step).

import { DeviceSetting } from './device-setting.svelte.js';

export type Theme = 'system' | 'light' | 'dark';

export const THEMES: readonly Theme[] = ['system', 'light', 'dark'];

export const theme = new DeviceSetting<Theme>('schplitt-theme', THEMES, 'system', (value) => {
	const root = document.documentElement;
	root.classList.toggle('light', value === 'light');
	root.classList.toggle('dark', value === 'dark');
});
