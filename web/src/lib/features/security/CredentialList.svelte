<script lang="ts">
	import { m } from '#lib/paraglide/messages.js';
	import { getLocale } from '#lib/paraglide/runtime.js';

	interface Credential {
		id: string;
		name: string | null;
		createdAt: string | null;
	}

	let {
		credentials,
		unnamed,
		deleteUrl
	}: {
		credentials: Credential[];
		/** Shown for one without a name. */
		unnamed: string;
		deleteUrl: (credential: Credential) => string;
	} = $props();

	const dates = new Intl.DateTimeFormat(getLocale(), { dateStyle: 'medium' });
</script>

<!-- Full page loads: the server handles these links, so resolve() for app
     routes does not apply. -->
<!-- eslint-disable svelte/no-navigation-without-resolve -->
{#if credentials.length > 0}
	<ul class="mt-4 divide-y divide-line rounded-lg border border-line">
		{#each credentials as credential (credential.id)}
			{@const name = credential.name ?? unnamed}
			<li class="flex items-center justify-between gap-4 py-2 pr-2 pl-4">
				<div class="min-w-0">
					<p class="font-medium break-words">{name}</p>
					{#if credential.createdAt}
						<p class="text-sm text-muted">
							{m.passkey_since({ date: dates.format(new Date(credential.createdAt)) })}
						</p>
					{/if}
				</div>
				<a
					href={deleteUrl(credential)}
					data-sveltekit-reload
					class="btn-quiet shrink-0 text-danger"
					aria-label={m.passkey_delete({ name })}>{m.delete()}</a
				>
			</li>
		{/each}
	</ul>
{/if}
<!-- eslint-enable svelte/no-navigation-without-resolve -->
