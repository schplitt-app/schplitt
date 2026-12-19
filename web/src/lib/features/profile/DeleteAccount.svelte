<script lang="ts">
	import { resolve } from '$app/paths';

	import Trash from '@lucide/svelte/icons/trash-2';

	import { ApiError } from '#lib/api/client.js';
	import { errorMessage } from '#lib/api/error-message.js';
	import { ACCOUNT_DELETED } from '#lib/features/session/current-user.js';
	import FormDialog from '#lib/features/shell/FormDialog.svelte';
	import SettingsCard from '#lib/features/settings/SettingsCard.svelte';
	import { m } from '#lib/paraglide/messages.js';

	import {
		confirmsDeletion,
		deleteAccount,
		fetchAccountDeletion,
		type AccountDeletion
	} from './account-deletion.js';

	let open = $state(false);
	let deletion: AccountDeletion | null = $state(null);
	let loadError: string | null = $state(null);
	let typed = $state('');
	let busy = $state(false);
	let error: string | null = $state(null);

	const word = m.account_delete_word();
	const confirmed = $derived(confirmsDeletion(typed, word));

	async function load() {
		deletion = null;
		loadError = null;
		try {
			deletion = await fetchAccountDeletion();
		} catch (cause) {
			loadError = errorMessage(cause);
		}
	}

	function start() {
		typed = '';
		error = null;
		open = true;
		void load();
	}

	async function submit(event: SubmitEvent) {
		event.preventDefault();
		if (!confirmed || busy) return;
		busy = true;
		error = null;
		try {
			await deleteAccount();
			// The session is gone: a full load shows the sign-in page.
			window.location.assign(`${resolve('/(signed-in)')}?${ACCOUNT_DELETED}`);
		} catch (cause) {
			if (cause instanceof ApiError && cause.code === 'sole_owner') {
				// A group needs another admin now; show which.
				await load();
			} else {
				error = errorMessage(cause);
			}
			busy = false;
		}
	}
</script>

<SettingsCard icon={Trash} title={m.account_delete_title()} danger onclick={start} />

<FormDialog bind:open title={m.account_delete_title()} description={m.account_delete_hint()}>
	{#if loadError}
		<p role="alert" class="mt-4 rounded-lg border border-danger/40 px-4 py-3 text-danger">
			{loadError}
		</p>
	{:else if !deletion}
		<p class="mt-4 text-muted" role="status">{m.loading()}</p>
	{:else if deletion.blockingGroups.length > 0}
		<p class="mt-4">{m.account_delete_blocked()}</p>
		<ul class="mt-2 list-disc pl-6">
			{#each deletion.blockingGroups as group (group.id)}
				<li>
					<a
						class="underline"
						href={resolve('/(signed-in)/groups/[groupId]/members', { groupId: group.id })}
						onclick={() => (open = false)}>{group.name}</a
					>
				</li>
			{/each}
		</ul>
	{:else}
		<form class="mt-4 flex flex-col gap-4" onsubmit={submit}>
			<ul class="list-disc space-y-2 pl-6">
				<li>{m.account_delete_placeholders()}</li>
				{#if deletion.deletedGroups.length > 0}
					<li>
						{m.account_delete_groups({
							groups: deletion.deletedGroups.map((group) => group.name).join(', ')
						})}
					</li>
				{/if}
				<li>
					{deletion.providerAccount
						? m.account_delete_provider_too()
						: m.account_delete_provider_stays()}
				</li>
			</ul>
			<label class="flex flex-col gap-1">
				<span class="font-medium">{m.account_delete_confirm({ word })}</span>
				<input class="field" bind:value={typed} autocomplete="off" spellcheck="false" />
			</label>
			{#if error}
				<p role="alert" class="rounded-lg border border-danger/40 px-4 py-3 text-danger">
					{error}
				</p>
			{/if}
			<button
				type="submit"
				class="btn self-end bg-danger text-paper hover:bg-danger/90"
				disabled={!confirmed || busy}
			>
				{m.account_delete_final()}
			</button>
		</form>
	{/if}
</FormDialog>
