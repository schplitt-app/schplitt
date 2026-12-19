<script lang="ts">
	import { page } from '$app/state';
	import { m } from '#lib/paraglide/messages.js';

	import { ADD_PASSKEY_URL, passkeyResult, type PasskeyOptions } from './passkeys.js';

	let { options }: { options: PasskeyOptions } = $props();

	const result = $derived(passkeyResult(page.url.searchParams));
</script>

<p class="max-w-prose text-muted">{m.passkey_hint()}</p>

{#if result === 'failed' || result === 'other_account'}
	<p role="alert" class="mt-4 rounded-lg border border-danger/40 px-4 py-3 text-danger">
		{result === 'failed' ? m.passkey_failed() : m.passkey_other_account()}
	</p>
{:else if result}
	<p role="status" class="mt-4 rounded-lg border border-line px-4 py-3">
		{result === 'added' ? m.passkey_added() : m.passkey_cancelled()}
	</p>
{/if}

<div class="mt-4 flex flex-wrap items-center gap-x-6 gap-y-3">
	<!-- Full page loads: the server and the identity provider handle these,
	     so resolve() for app routes does not apply. -->
	<!-- eslint-disable svelte/no-navigation-without-resolve -->
	<a href={ADD_PASSKEY_URL} data-sveltekit-reload class="btn-quiet">{m.passkey_add()}</a>
	{#if options.manageUrl}
		<a href={options.manageUrl} rel="external" class="text-sm text-muted underline hover:text-ink"
			>{m.passkey_manage()}</a
		>
	{/if}
	<!-- eslint-enable svelte/no-navigation-without-resolve -->
</div>
