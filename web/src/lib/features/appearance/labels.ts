import { m } from '#lib/paraglide/messages.js';

import type { Accent } from './accent.svelte.js';
import type { Language } from './language.js';
import type { Theme } from './theme.svelte.js';

export const themeLabels: Record<Theme, () => string> = {
	system: m.theme_system,
	light: m.theme_light,
	dark: m.theme_dark
};

export const accentLabels: Record<Accent, () => string> = {
	jade: m.accent_jade,
	ocean: m.accent_ocean,
	indigo: m.accent_indigo,
	plum: m.accent_plum,
	rust: m.accent_rust,
	ochre: m.accent_ochre,
	slate: m.accent_slate
};

/** Each language in its own name, so it can be found without reading the other. */
export function languageLabel(language: Language): string {
	if (language === 'auto') return m.language_auto();
	return new Intl.DisplayNames(language, { type: 'language' }).of(language) ?? language;
}
