<script lang="ts">
	import { page } from '$app/state';
	import { m } from '#lib/paraglide/messages.js';
	import { getLocale } from '#lib/paraglide/runtime.js';

	import {
		ADD_PASSKEY_URL,
		deletePasskeyUrl,
		type Passkey,
		type PasskeyOptions,
		passkeyResult
	} from './passkeys.js';

	let { options, passkeys }: { options: PasskeyOptions; passkeys: Promise<Passkey[] | null> } =
		$props();

	const result = $derived(passkeyResult(page.url.searchParams));
	const messages = {
		added: m.passkey_added,
		cancelled: m.passkey_cancelled,
		failed: m.passkey_failed,
		other_account: m.passkey_other_account,
		deleted: m.passkey_deleted,
		kept: m.passkey_kept,
		delete_failed: m.passkey_delete_failed
	};
	const failed = $derived(
		result === 'failed' || result === 'other_account' || result === 'delete_failed'
	);
	// The list makes the provider's page needless, unless the browser is
	// signed in there with another account.
	const otherAccount = $derived(result === 'other_account' || result === 'delete_failed');
	const dates = new Intl.DateTimeFormat(getLocale(), { dateStyle: 'medium' });
</script>

<p class="max-w-prose text-muted">{m.passkey_hint()}</p>

{#if result}
	<p
		role={failed ? 'alert' : 'status'}
		class={[
			'mt-4 rounded-lg border px-4 py-3',
			failed ? 'border-danger/40 text-danger' : 'border-line'
		]}
	>
		{messages[result]()}
	</p>
{/if}

<!-- Full page loads: the server and the identity provider handle these
     links, so resolve() for app routes does not apply. -->
<!-- eslint-disable svelte/no-navigation-without-resolve -->
{#snippet content(list: Passkey[] | null | undefined)}
	{#if list && list.length > 0}
		<ul class="mt-4 divide-y divide-line rounded-lg border border-line">
			{#each list as passkey (passkey.id)}
				{@const name = passkey.name ?? m.passkey_unnamed()}
				<li class="flex items-center justify-between gap-4 py-2 pr-2 pl-4">
					<div class="min-w-0">
						<p class="font-medium break-words">{name}</p>
						{#if passkey.createdAt}
							<p class="text-sm text-muted">
								{m.passkey_since({ date: dates.format(new Date(passkey.createdAt)) })}
							</p>
						{/if}
					</div>
					<a
						href={deletePasskeyUrl(passkey)}
						data-sveltekit-reload
						class="btn-quiet shrink-0 text-danger"
						aria-label={m.passkey_delete({ name })}>{m.delete()}</a
					>
				</li>
			{/each}
		</ul>
	{/if}

	<div class="mt-4 flex flex-wrap items-center gap-x-6 gap-y-3">
		<a href={ADD_PASSKEY_URL} data-sveltekit-reload class="btn-quiet">{m.passkey_add()}</a>
		{#if options.manageUrl && (otherAccount || list === null)}
			<a href={options.manageUrl} rel="external" class="text-sm text-muted underline hover:text-ink"
				>{m.passkey_manage()}</a
			>
		{/if}
	</div>
{/snippet}
{#await passkeys}
	{@render content(undefined)}
{:then list}
	{@render content(list)}
{/await}
<!-- eslint-enable svelte/no-navigation-without-resolve -->
