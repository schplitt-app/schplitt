<script lang="ts">
	import { page } from '$app/state';
	import { m } from '#lib/paraglide/messages.js';

	import CredentialList from './CredentialList.svelte';
	import {
		ADD_PASSKEY_URL,
		deletePasskeyUrl,
		type Passkey,
		passkeyResult,
		type SecurityOptions
	} from './security.js';
	import SecurityResult from './SecurityResult.svelte';

	let { options, passkeys }: { options: SecurityOptions; passkeys: Promise<Passkey[] | null> } =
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
</script>

<p class="mt-1 max-w-prose text-muted">{m.passkey_hint()}</p>

{#if result}
	<SecurityResult {failed} text={messages[result]()} />
{/if}

<!-- Full page loads: the server and the identity provider handle these
     links, so resolve() for app routes does not apply. -->
<!-- eslint-disable svelte/no-navigation-without-resolve -->
{#snippet content(list: Passkey[] | null | undefined)}
	<CredentialList
		credentials={list ?? []}
		unnamed={m.passkey_unnamed()}
		deleteUrl={deletePasskeyUrl}
	/>

	<div class="mt-4 flex flex-wrap items-center gap-x-6 gap-y-3">
		<a href={ADD_PASSKEY_URL} data-sveltekit-reload class="btn-quiet">{m.passkey_add()}</a>
		{#if options.credentialsUrl && (otherAccount || list === null)}
			<a
				href={options.credentialsUrl}
				rel="external"
				class="text-sm text-muted underline hover:text-ink">{m.passkey_manage()}</a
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
