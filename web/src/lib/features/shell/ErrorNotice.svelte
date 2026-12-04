<script lang="ts">
	import { resolve } from '$app/paths';
	import { page } from '$app/state';

	import { loginUrl, returnPath } from '#lib/features/session/current-user.js';
	import { m } from '#lib/paraglide/messages.js';

	let { status, message }: { status: number; message: string | undefined } = $props();

	// SvelteKit's own 404 for unknown paths says "Not Found" in English.
	const text = $derived(status === 404 && message === 'Not Found' ? m.page_not_found() : message);
</script>

<svelte:head>
	<title>{m.error_page_title()} – {m.app_name()}</title>
</svelte:head>

<section class="flex flex-col items-start gap-4">
	<h1 class="text-3xl font-bold">{m.error_page_title()}</h1>
	{#if text}
		<p class="max-w-prose text-lg">{text}</p>
	{/if}
	{#if status === 401}
		<!-- The server handles this path, see SignIn.svelte. -->
		<!-- eslint-disable svelte/no-navigation-without-resolve -->
		<a
			href={loginUrl(returnPath(page.url.pathname, page.url.search))}
			data-sveltekit-reload
			class="btn-primary">{m.sign_in()}</a
		>
		<!-- eslint-enable svelte/no-navigation-without-resolve -->
	{:else}
		<a href={resolve('/(signed-in)')} class="btn-primary">{m.error_back_home()}</a>
	{/if}
</section>
