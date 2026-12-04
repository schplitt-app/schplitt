// Dates of entries: ISO days without a time zone, as the server keeps them.

/** Today in the browser's time zone, e.g. "2026-11-08". */
export function today(now: Date = new Date()): string {
	const month = String(now.getMonth() + 1).padStart(2, '0');
	const day = String(now.getDate()).padStart(2, '0');
	return `${now.getFullYear()}-${month}-${day}`;
}

/** The day at midnight UTC; unlike `Date.UTC`, years below 100 stay as they are. */
export function utcDay(year: number, month: number, day: number): Date {
	const date = new Date(0);
	date.setUTCFullYear(year, month - 1, day);
	return date;
}

function parts(iso: string): [number, number, number] {
	const [year, month, day] = iso.split('-').map(Number);
	return [year, month, day];
}

/** Whether the text is a valid day with a four-digit year, as the server takes it. */
export function isIsoDate(text: string): boolean {
	const match = /^(\d{4})-(\d{2})-(\d{2})$/.exec(text);
	if (!match) return false;
	const [year, month, day] = parts(text);
	const date = utcDay(year, month, day);
	return (
		year >= 1 &&
		date.getUTCFullYear() === year &&
		date.getUTCMonth() === month - 1 &&
		date.getUTCDate() === day
	);
}

/** "Sonntag, 8. November 2026"; the year only when it is not `currentYear`. */
export function dayLabel(iso: string, locale: string, currentYear?: number): string {
	const [year, month, day] = parts(iso);
	const date = utcDay(year, month, day);
	return new Intl.DateTimeFormat(locale, {
		weekday: 'long',
		day: 'numeric',
		month: 'long',
		year: year === currentYear ? undefined : 'numeric',
		timeZone: 'UTC'
	}).format(date);
}

/** "8. Nov. 2026", short. */
export function shortDate(iso: string, locale: string): string {
	return new Intl.DateTimeFormat(locale, { dateStyle: 'medium', timeZone: 'UTC' }).format(
		utcDay(...parts(iso))
	);
}

/**
 * The filter with one end of its period set. The other end is dropped if
 * the period would end before it starts, which the server refuses.
 */
export function withPeriodEnd<T extends { from: string; to: string }>(
	filter: T,
	key: 'from' | 'to',
	value: string
): T {
	const next = { ...filter, [key]: value };
	if (next.from && next.to && next.to < next.from) {
		next[key === 'from' ? 'to' : 'from'] = '';
	}
	return next;
}
