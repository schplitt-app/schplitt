<script lang="ts">
	import { page } from '$app/state';
	import Mark from '#lib/features/brand/Mark.svelte';
	import LegalLinks from '#lib/features/legal/LegalLinks.svelte';
	import { m } from '#lib/paraglide/messages.js';

	import { ACCOUNT_DELETED, loginError, loginUrl, returnPath } from './current-user.js';

	const error = $derived(loginError(page.url.searchParams));
	const accountDeleted = $derived(page.url.searchParams.has(ACCOUNT_DELETED));
	const errorMessages = {
		cancelled: m.login_error_cancelled,
		failed: m.login_error_failed,
		unavailable: m.login_error_unavailable
	};
</script>

<svelte:head>
	<title>{m.app_name()}</title>
</svelte:head>

<main class="mx-auto flex min-h-dvh max-w-xl flex-col justify-center gap-8 px-6 py-16">
	<h1
		class="flex items-center gap-4 text-6xl font-extrabold tracking-tight [font-stretch:75%] sm:text-7xl"
	>
		<Mark class="size-16 shrink-0 text-accent sm:size-20" />
		{m.app_name()}
	</h1>
	<p class="max-w-prose text-xl text-muted">{m.sign_in_intro()}</p>

	{#if accountDeleted}
		<p role="status" class="rounded-lg border border-line px-4 py-3">{m.account_deleted()}</p>
	{/if}

	{#if error}
		<p role="alert" class="rounded-lg border border-danger/40 px-4 py-3 text-danger">
			{errorMessages[error]()}
		</p>
	{/if}

	<!-- A full page load: the server, not the SPA router, handles this path,
	     so resolve() for app routes does not apply. -->
	<!-- eslint-disable svelte/no-navigation-without-resolve -->
	<a
		href={loginUrl(returnPath(page.url.pathname, page.url.search))}
		data-sveltekit-reload
		class="btn-primary self-start px-8 text-lg">{m.sign_in()}</a
	>
	<!-- eslint-enable svelte/no-navigation-without-resolve -->

	<LegalLinks links={page.data.legalLinks ?? Promise.resolve({})} class="mt-8" />
</main>
