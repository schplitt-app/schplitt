<script lang="ts">
	import { resolve } from '$app/paths';

	import Mark from '#lib/features/brand/Mark.svelte';
	import { loginUrl } from '#lib/features/session/current-user.js';
	import { m } from '#lib/paraglide/messages.js';

	import type { PageProps } from './$types';

	let { data }: PageProps = $props();
</script>

<!-- Where the identity provider sends people who signed up from the app,
     once they confirmed their address in the browser: the app cannot be
     reached from there except through a link. -->

<svelte:head>
	<title>{m.signed_up_page_title()} – {m.app_name()}</title>
</svelte:head>

<main class="mx-auto flex min-h-dvh max-w-xl flex-col justify-center gap-6 px-6 py-16">
	<p class="flex items-center gap-3 text-4xl font-extrabold tracking-tight [font-stretch:75%]">
		<Mark class="size-11 shrink-0 text-accent" />
		{m.app_name()}
	</p>
	<h1 class="text-3xl font-bold">{m.signed_up_title()}</h1>
	<p class="max-w-prose text-lg text-muted">{m.signed_up_app_hint()}</p>

	<!-- Opens the app if it is installed; the browser does nothing otherwise. -->
	<!-- eslint-disable svelte/no-navigation-without-resolve -->
	<a href="schplitt://signed-up" class="btn-primary self-start px-8 text-lg"
		>{m.signed_up_open_app()}</a
	>
	{#if data.user}
		<a href={resolve('/(signed-in)')} class="btn-quiet self-start border border-line"
			>{m.signed_up_browser()}</a
		>
	{:else}
		<!-- A full page load: the server handles this path (see SignIn.svelte). -->
		<a
			href={loginUrl(resolve('/(signed-in)'))}
			data-sveltekit-reload
			class="btn-quiet self-start border border-line">{m.signed_up_browser()}</a
		>
	{/if}
	<!-- eslint-enable svelte/no-navigation-without-resolve -->
</main>
