// The group last opened in this browser, so wide screens start there
// instead of on a list that the left column shows anyway.

const KEY = 'schplitt-last-group';

/** Wide enough for the groups and members on the left (Tailwind's `lg`). */
export const WIDE_QUERY = '(min-width: 64rem)';

/** Wide enough for the balances next to the entries too (Tailwind's `xl`). */
export const WIDEST_QUERY = '(min-width: 80rem)';

export function rememberGroup(groupId: string): void {
	try {
		localStorage.setItem(KEY, groupId);
	} catch {
		// Storage blocked: wide screens start with the first group.
	}
}

/** The group to start with: the last one opened if the user is still in it, else the first. */
export function startGroup(groups: readonly { id: string }[]): string | null {
	let last: string | null = null;
	try {
		last = localStorage.getItem(KEY);
	} catch {
		// Storage blocked.
	}
	return groups.find((group) => group.id === last)?.id ?? groups[0]?.id ?? null;
}
