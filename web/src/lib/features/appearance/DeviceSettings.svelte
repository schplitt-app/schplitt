<script lang="ts">
	import { m } from '#lib/paraglide/messages.js';
	import { locales, type Locale } from '#lib/paraglide/runtime.js';

	import { ACCENTS, accent, type Accent } from './accent.svelte.js';
	import { chooseLanguage, storedLanguage, type Language } from './language.js';
	import { THEMES, theme, type Theme } from './theme.svelte.js';

	const themeLabels: Record<Theme, () => string> = {
		system: m.theme_system,
		light: m.theme_light,
		dark: m.theme_dark
	};
	const accentLabels: Record<Accent, () => string> = {
		jade: m.accent_jade,
		ocean: m.accent_ocean,
		indigo: m.accent_indigo,
		plum: m.accent_plum,
		rust: m.accent_rust,
		ochre: m.accent_ochre,
		slate: m.accent_slate
	};
	// Each language in its own name, so it can be found without reading the other.
	function localeName(locale: Locale): string {
		return new Intl.DisplayNames(locale, { type: 'language' }).of(locale) ?? locale;
	}

	const language = storedLanguage();
	const languages: Language[] = ['auto', ...locales];
	let selectedLanguage = $state(language);

	function changeLanguage() {
		// Without storage nothing changes, so the choice shows that too.
		if (!chooseLanguage(selectedLanguage)) selectedLanguage = language;
	}
</script>

<div class="flex flex-col gap-8">
	<fieldset class="flex flex-col gap-2">
		<legend class="mb-1 font-semibold">{m.menu_appearance()}</legend>
		{#each THEMES as option (option)}
			<label class="flex min-h-11 items-center gap-3">
				<input
					type="radio"
					name="theme"
					class="size-5 accent-accent"
					value={option}
					bind:group={theme.current}
				/>
				{themeLabels[option]()}
			</label>
		{/each}
	</fieldset>

	<fieldset>
		<legend class="mb-3 font-semibold">{m.accent_title()}</legend>
		<div class="flex flex-wrap gap-x-2 gap-y-3">
			{#each ACCENTS as option (option)}
				<label class="relative flex w-18 cursor-pointer flex-col items-center gap-1.5 text-sm">
					<!-- Invisible, over the swatch, so it takes taps and focus there. -->
					<input
						type="radio"
						name="accent"
						class="peer absolute top-0 left-1/2 size-10 -translate-x-1/2 cursor-pointer opacity-0"
						value={option}
						bind:group={accent.current}
					/>
					<span
						aria-hidden="true"
						data-accent={option}
						class="size-10 rounded-full bg-accent ring-ink ring-offset-2 ring-offset-paper peer-checked:ring-2 peer-focus-visible:outline-2 peer-focus-visible:outline-offset-4 peer-focus-visible:outline-ink"
					></span>
					{accentLabels[option]()}
				</label>
			{/each}
		</div>
	</fieldset>

	<fieldset class="flex flex-col gap-2">
		<legend class="mb-1 font-semibold">{m.menu_language()}</legend>
		{#each languages as option (option)}
			<label class="flex min-h-11 items-center gap-3" lang={option === 'auto' ? undefined : option}>
				<input
					type="radio"
					name="language"
					class="size-5 accent-accent"
					value={option}
					bind:group={selectedLanguage}
					onchange={changeLanguage}
				/>
				{option === 'auto' ? m.language_auto() : localeName(option)}
			</label>
		{/each}
	</fieldset>
</div>
