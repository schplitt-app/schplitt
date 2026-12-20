// See https://svelte.dev/docs/kit/types#app.d.ts
// for information about these interfaces
declare global {
	/** From package.json and Git, set in vite.config.ts. */
	const __APP_VERSION__: string;
	const __APP_COMMIT__: string | null;

	namespace App {
		// interface Error {}
		// interface Locals {}
		// interface PageData {}
		// interface PageState {}
		// interface Platform {}
	}
}

export {};
