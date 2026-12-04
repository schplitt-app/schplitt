/** The first character of a name as the reader sees it, upper-cased, for avatars. */
export function initial(name: string, locale: string): string {
	const segments = new Intl.Segmenter(locale, { granularity: 'grapheme' }).segment(name.trim());
	const first = segments[Symbol.iterator]().next();
	return first.done ? '?' : first.value.segment.toLocaleUpperCase(locale);
}
