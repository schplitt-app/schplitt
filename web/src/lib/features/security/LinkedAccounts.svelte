<script lang="ts">
	import ConfirmDialog from '#lib/features/shell/ConfirmDialog.svelte';
	import { m } from '#lib/paraglide/messages.js';

	import { type LinkedAccount, linkAccountUrl, UNLINK_ACCOUNT_ACTION } from './security.js';

	let { accounts }: { accounts: LinkedAccount[] } = $props();

	let asking = $state(false);
	let chosen: LinkedAccount | undefined = $state();
	let form: HTMLFormElement | undefined = $state();

	function ask(account: LinkedAccount) {
		chosen = account;
		asking = true;
	}
</script>

<p class="mt-1 max-w-prose text-muted">{m.security_linked_hint()}</p>
<ul class="mt-4 divide-y divide-line rounded-lg border border-line">
	{#each accounts as account (account.provider)}
		<li class="flex items-center justify-between gap-4 py-2 pr-2 pl-4">
			<div class="min-w-0">
				<p class="font-medium break-words">{account.name}</p>
				{#if account.linked}
					<p class="text-sm break-words text-muted">
						{account.account ?? m.security_linked()}
					</p>
					{#if !account.canUnlink}
						<p class="text-sm text-muted">{m.security_linked_only()}</p>
					{/if}
				{/if}
			</div>
			{#if !account.linked}
				<!-- A full page load: the server handles this link. -->
				<!-- eslint-disable svelte/no-navigation-without-resolve -->
				<a
					href={linkAccountUrl(account)}
					data-sveltekit-reload
					class="btn-quiet shrink-0"
					aria-label={m.security_link_named({ name: account.name })}>{m.security_link()}</a
				>
				<!-- eslint-enable svelte/no-navigation-without-resolve -->
			{:else if account.canUnlink}
				<button
					type="button"
					class="btn-quiet shrink-0 text-danger"
					aria-label={m.security_unlink_named({ name: account.name })}
					onclick={() => ask(account)}>{m.security_unlink()}</button
				>
			{/if}
		</li>
	{/each}
</ul>

<!-- A form post sends the Origin header the server checks (ADR 0002). -->
<form method="post" action={UNLINK_ACCOUNT_ACTION} bind:this={form} hidden>
	<input type="hidden" name="provider" value={chosen?.provider} />
</form>
<ConfirmDialog
	bind:open={asking}
	title={m.security_unlink_title({ name: chosen?.name ?? '' })}
	question={m.security_unlink_question({ name: chosen?.name ?? '' })}
	confirmLabel={m.security_unlink()}
	onconfirm={async () => form?.submit()}
/>
