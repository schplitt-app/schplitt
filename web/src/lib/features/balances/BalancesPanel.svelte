<script lang="ts">
	import { onMount } from 'svelte';

	import { invalidate } from '$app/navigation';
	import BellRing from '@lucide/svelte/icons/bell-ring';

	import { errorMessage } from '#lib/api/error-message.js';
	import type { Currency } from '#lib/features/currencies/currencies.js';
	import { memberName, type Group } from '#lib/features/groups/groups.js';
	import { m } from '#lib/paraglide/messages.js';

	import BalanceList from './BalanceList.svelte';
	import type { Balances, Transfer } from './balances.js';
	import { debtorsToRemind, remindedAt, remindToPay, type Reminder } from './reminders.js';
	import TransferList from './TransferList.svelte';

	// How the group settles up and everyone's balance, with recording a
	// transfer as paid and reminders (ADR 0008): next to the entries on
	// wide screens, folded out below the user's balance on narrower ones.
	let {
		group,
		balances,
		currencies,
		reminders,
		onrecord,
		card = false
	}: {
		group: Group;
		balances: Balances;
		currencies: Currency[];
		/** Sent in the last 24 hours, so the panel shows whom the user may remind again. */
		reminders: Reminder[];
		onrecord: (transfer: Transfer) => void;
		/** Inside a card next to the entries: smaller headings, transfers as rows. */
		card?: boolean;
	} = $props();

	const id = $props.id();

	/** The member being reminded, or "all"; null while idle. */
	let reminding: string | null = $state(null);
	let reminderStatus = $state('');
	let reminderError = $state('');
	// Ticks every minute, so "reminded … ago" and the 24 hours keep up on
	// a page left open.
	let tick = $state(0);
	onMount(() => {
		const timer = setInterval(() => tick++, 60_000);
		return () => clearInterval(timer);
	});
	const now = $derived.by(() => {
		// Read again with each tick and whenever the reminders change.
		void tick;
		void reminders;
		return new Date();
	});
	const debtors = $derived(debtorsToRemind(group, balances.transfers));
	const allReminded = $derived(debtors.every((id) => remindedAt(reminders, id, now) !== null));

	async function remind(memberId?: string) {
		reminding = memberId ?? 'all';
		reminderStatus = '';
		reminderError = '';
		try {
			const sent = await remindToPay(group.id, memberId);
			const names = sent.map((reminder) => memberName(group, reminder.memberId)).join(', ');
			reminderStatus = m.reminder_sent({ names });
			await invalidate('app:reminders');
		} catch (cause) {
			reminderError = errorMessage(cause);
		} finally {
			reminding = null;
		}
	}
</script>

<section aria-labelledby="{id}-transfers-title">
	<h2 id="{id}-transfers-title" class={['font-bold', card ? 'text-lg' : 'text-xl']}>
		{m.transfers_title()}
	</h2>
	{#if balances.transfers.length === 0}
		<p class="mt-3 max-w-prose text-lg text-muted">{m.transfers_none()}</p>
	{:else}
		<p class="mt-1 max-w-prose text-muted">{m.transfers_hint()}</p>
		<div class="mt-4">
			<TransferList
				{group}
				{balances}
				{currencies}
				{reminders}
				{now}
				{reminding}
				{onrecord}
				rows={card}
				onremind={(transfer) => remind(transfer.fromMemberId)}
			/>
		</div>
		{#if debtors.length > 0}
			<div class="mt-4 flex flex-wrap items-center gap-x-4 gap-y-2">
				{#if allReminded}
					<p class="text-muted">{m.reminder_all_reminded()}</p>
				{:else}
					<button
						type="button"
						class="btn-quiet border border-line"
						disabled={reminding !== null}
						onclick={() => remind()}
					>
						<BellRing class="size-4" aria-hidden="true" />
						{m.reminder_ask_all()}
					</button>
					<p class="max-w-prose text-sm text-muted">{m.reminder_ask_all_hint()}</p>
				{/if}
			</div>
		{/if}
		<p class="mt-3" role="status">{reminderStatus}</p>
		{#if reminderError}
			<p class="mt-3 text-danger" aria-live="polite">{reminderError}</p>
		{/if}
	{/if}
</section>

<section
	class={card ? 'mt-6 border-t border-line pt-6' : 'mt-10'}
	aria-labelledby="{id}-balances-title"
>
	<h2 id="{id}-balances-title" class={['font-bold', card ? 'text-lg' : 'text-xl']}>
		{m.balances_title()}
	</h2>
	<div class="mt-3">
		<BalanceList {group} {balances} {currencies} />
	</div>
</section>
