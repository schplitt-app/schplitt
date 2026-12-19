import { goto } from '$app/navigation';
import { page } from '$app/state';

/**
 * Which topic of a settings page is open in its modal. It is the address's
 * hash, so the browser's back button closes the modal and links lead into it.
 */
export class SettingsModal {
	readonly #topic: () => string | null;
	/** Opened from the page itself, whose entry is the one before in the history. */
	#fromPage = false;
	#closing = false;

	/** `topic` reads the open topic from the address, by default its hash. */
	constructor(topic: () => string | null = () => page.url.hash.slice(1) || null) {
		this.#topic = topic;
		$effect(() => {
			// The address arrived at another topic or none.
			void this.open;
			this.#closing = false;
		});
	}

	get open(): string | null {
		return this.#topic();
	}

	/** The user follows a card's link to its topic. */
	opening() {
		this.#fromPage = true;
	}

	close() {
		if (this.#closing || this.open === null) return;
		this.#closing = true;
		if (this.#fromPage) {
			this.#fromPage = false;
			history.back();
			return;
		}
		// Came in by a link: stay on the page, without the topic.
		// The page's own address, so there is no route to resolve.
		// eslint-disable-next-line svelte/no-navigation-without-resolve
		void goto(page.url.pathname, { replace: true, reset: false });
	}
}
