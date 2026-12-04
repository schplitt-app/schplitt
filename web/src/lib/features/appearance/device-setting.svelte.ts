// A choice that stays in this browser (ADR 0004): stored in local storage,
// left out while it is the default, and applied to the page right away.

export class DeviceSetting<T extends string> {
	#current: T = $state() as T;

	constructor(
		private readonly key: string,
		readonly options: readonly T[],
		private readonly fallback: T,
		private readonly apply: (value: T) => void
	) {
		this.#current = fallback;
	}

	/** Reads the stored choice and applies it; call once at start. */
	load() {
		this.#current = this.stored();
		this.apply(this.#current);
	}

	get current(): T {
		return this.#current;
	}

	set current(value: T) {
		this.#current = value;
		this.apply(value);
		try {
			if (value === this.fallback) {
				localStorage.removeItem(this.key);
			} else {
				localStorage.setItem(this.key, value);
			}
		} catch {
			// Storage blocked: the choice lasts until the page reloads.
		}
	}

	private stored(): T {
		try {
			const value = localStorage.getItem(this.key);
			return this.options.find((option) => option === value) ?? this.fallback;
		} catch {
			return this.fallback;
		}
	}
}
