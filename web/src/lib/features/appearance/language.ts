// The interface language: the browser's, unless the user picked one in
// this browser (ADR 0004); English if the browser asks for none the app
// speaks, like the app and notifications. Paraglide asks the
// `custom-device` strategy first and `custom-fallback` last
// (vite.config.ts). Unlike Paraglide's own localStorage strategy, it
// stores only a choice the user made, so "automatic" keeps following the
// browser.

import { defineCustomClientStrategy, isLocale, type Locale } from '#lib/paraglide/runtime.js';

export type Language = 'auto' | Locale;

const STORAGE_KEY = 'schplitt-locale';

/** The language chosen in this browser, `auto` if none. */
export function storedLanguage(): Language {
	try {
		const value = localStorage.getItem(STORAGE_KEY);
		return value !== null && isLocale(value) ? value : 'auto';
	} catch {
		return 'auto';
	}
}

/**
 * Stores the choice and reloads the page, which then shows it. Returns
 * `false` if storage is blocked: the page then stays in its language.
 */
export function chooseLanguage(language: Language): boolean {
	try {
		if (language === 'auto') {
			localStorage.removeItem(STORAGE_KEY);
		} else {
			localStorage.setItem(STORAGE_KEY, language);
		}
	} catch {
		return false;
	}
	window.location.reload();
	return true;
}

/** Lets Paraglide read the choice; call before the first `getLocale()`. */
export function registerLanguageStrategy() {
	defineCustomClientStrategy('custom-device', {
		getLocale: () => {
			const language = storedLanguage();
			return language === 'auto' ? undefined : language;
		},
		// Paraglide also calls this with the locale it found by itself;
		// only chooseLanguage stores a choice.
		setLocale: () => {}
	});
	// German stays the base locale of the messages.
	defineCustomClientStrategy('custom-fallback', {
		getLocale: () => FALLBACK_LOCALE,
		setLocale: () => {}
	});
}

/** The language when the browser asks for none the app speaks. */
export const FALLBACK_LOCALE: Locale = 'en';
