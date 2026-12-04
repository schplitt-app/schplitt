<script lang="ts">
	import '../app.css';

	import { invalidate } from '$app/navigation';
	import { accent } from '#lib/features/appearance/accent.svelte.js';
	import { theme } from '#lib/features/appearance/theme.svelte.js';
	import { m } from '#lib/paraglide/messages.js';
	import { getLocale, getTextDirection } from '#lib/paraglide/runtime.js';
	import appleTouchIcon from '#lib/assets/apple-touch-icon.png';
	import favicon from '#lib/assets/favicon.svg';

	import type { LayoutProps } from './$types';

	let { data, children }: LayoutProps = $props();

	// app.html applied the stored theme and colour before the first paint;
	// this only lets the settings show them.
	theme.load();
	accent.load();

	$effect(() => {
		const locale = getLocale();
		document.documentElement.lang = locale;
		document.documentElement.dir = getTextDirection(locale);
	});
</script>

<svelte:head>
	<link rel="icon" href={favicon} type="image/svg+xml" />
	<link rel="apple-touch-icon" href={appleTouchIcon} />
	<title>{m.app_name()}</title>
</svelte:head>

{#if data.sessionError}
	<main class="mx-auto flex min-h-dvh max-w-xl flex-col justify-center gap-6 px-6">
		<h1 class="text-3xl font-bold">{m.app_name()}</h1>
		<p role="alert" class="text-lg">{data.sessionError}</p>
		<button type="button" class="btn-primary self-start" onclick={() => invalidate('app:session')}>
			{m.try_again()}
		</button>
	</main>
{:else}
	{@render children()}
{/if}
