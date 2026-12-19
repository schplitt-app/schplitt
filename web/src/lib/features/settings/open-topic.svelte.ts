import { goto } from '$app/navigation';
import { page } from '$app/state';
import { MediaQuery } from 'svelte/reactivity';

import { WIDE_QUERY } from '#lib/features/groups/last-group.js';

/**
 * Which topic of a settings page is open: next to the cards on wide
 * screens, in a modal below. It is the address's hash, so the browser's back
 * button closes the modal and links lead to the topic.
 */
export class OpenTopic {
	readonly #topic: () => string | null;
	readonly #wide = new MediaQuery(WIDE_QUERY);
	/** Opened from the page itself, whose entry is the one before in the history. */
	#fromPage = false;
	#closing = false;
	/** Counts up when the topic next to the cards starts afresh. */
	revision = $state(0);
	/** The topic next to the cards was just saved. */
	justSaved = $state(false);

	/** `topic` reads the open topic from the address, by default its hash. */
	constructor(topic: () => string | null = () => page.url.hash.slice(1) || null) {
		this.#topic = topic;
		$effect(() => {
			// The address arrived at another topic or none.
			if (this.id === null) this.#fromPage = false;
			this.#closing = false;
			this.justSaved = false;
		});
	}

	get id(): string | null {
		return this.#topic();
	}

	/**
	 * Wide enough to show the topic next to the cards: from the width that
	 * also shows the groups on the left, so the page has two layouts only.
	 */
	get wide(): boolean {
		return this.#wide.current;
	}

	/** The address of a topic, without the result of an earlier one. */
	href(id: string): string {
		return `${page.url.pathname}#${id}`;
	}

	/** The user follows a card's link to its topic. */
	follow(event: MouseEvent, id: string) {
		if (event.button !== 0 || event.metaKey || event.ctrlKey || event.shiftKey || event.altKey)
			return;
		if (!this.wide) {
			this.#fromPage = true;
			return;
		}
		// Looking through the topics leaves no trail in the history, so
		// back leads out of the settings.
		event.preventDefault();
		this.#replace(this.href(id));
	}

	/** The topic's changes are saved. */
	saved() {
		this.close();
		this.justSaved = this.wide;
	}

	/** Closes the modal; next to the cards, the topic starts afresh instead. */
	close() {
		if (this.wide) {
			this.justSaved = false;
			this.revision += 1;
			return;
		}
		if (this.#closing || this.id === null) return;
		this.#closing = true;
		if (this.#fromPage) {
			this.#fromPage = false;
			history.back();
			return;
		}
		// Came in by a link: stay on the page, without the topic.
		this.#replace(page.url.pathname);
	}

	#replace(address: string) {
		// The page's own address, so there is no route to resolve.
		// eslint-disable-next-line svelte/no-navigation-without-resolve
		void goto(address, { replace: true, reset: false });
	}
}
