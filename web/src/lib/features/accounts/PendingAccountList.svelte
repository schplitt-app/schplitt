<script lang="ts">
	import { errorMessage } from '#lib/api/error-message.js';
	import ConfirmDialog from '#lib/features/shell/ConfirmDialog.svelte';
	import { m } from '#lib/paraglide/messages.js';
	import { getLocale } from '#lib/paraglide/runtime.js';

	import { approveAccount, rejectAccount, type PendingAccount } from './pending-accounts.js';

	let {
		accounts,
		onchange
	}: {
		accounts: PendingAccount[];
		/** After an account was approved or declined, to load the list again. */
		onchange: () => Promise<void>;
	} = $props();

	const signedUp = new Intl.DateTimeFormat(getLocale(), {
		dateStyle: 'medium',
		timeStyle: 'short'
	});

	let busy: string | null = $state(null);
	let status: string | null = $state(null);
	let error: string | null = $state(null);
	let declining: PendingAccount | null = $state(null);
	let confirmOpen = $state(false);

	async function approve(account: PendingAccount) {
		busy = account.id;
		error = null;
		status = null;
		try {
			await approveAccount(account.id);
			status = m.account_approved({ name: account.displayName });
			await onchange();
		} catch (cause) {
			error = errorMessage(cause);
		} finally {
			busy = null;
		}
	}

	function askToDecline(account: PendingAccount) {
		declining = account;
		error = null;
		status = null;
		confirmOpen = true;
	}

	async function decline() {
		const account = declining;
		if (!account) return;
		busy = account.id;
		try {
			await rejectAccount(account.id);
			status = m.account_rejected({ name: account.displayName });
			await onchange();
		} finally {
			busy = null;
		}
	}
</script>

{#if status}
	<p role="status" class="mt-6 rounded-lg border border-line px-4 py-3">{status}</p>
{/if}
{#if error}
	<p role="alert" class="mt-6 rounded-lg border border-danger/40 px-4 py-3 text-danger">{error}</p>
{/if}

{#if accounts.length === 0}
	<p class="mt-6 text-muted">{m.accounts_empty()}</p>
{:else}
	<ul class="mt-6 divide-y divide-line border-y border-line">
		{#each accounts as account (account.id)}
			<li class="flex min-h-14 flex-wrap items-center gap-x-4 gap-y-2 py-3">
				<div class="min-w-0 flex-1">
					<p class="font-semibold">{account.displayName}</p>
					<p class="text-sm break-all text-muted">
						{#if account.email}{account.email} ·
						{/if}{m.accounts_signed_up({
							when: signedUp.format(new Date(account.registeredAt))
						})}
					</p>
				</div>
				<div class="flex gap-2">
					<button
						type="button"
						class="btn-primary"
						disabled={busy !== null}
						onclick={() => approve(account)}
					>
						{m.account_approve()}
					</button>
					<button
						type="button"
						class="btn-quiet text-danger"
						disabled={busy !== null}
						onclick={() => askToDecline(account)}
					>
						{m.account_reject()}
					</button>
				</div>
			</li>
		{/each}
	</ul>
{/if}

<ConfirmDialog
	bind:open={confirmOpen}
	title={m.account_reject_title()}
	question={m.account_reject_question({ name: declining?.displayName ?? '' })}
	confirmLabel={m.account_reject()}
	onconfirm={decline}
/>
