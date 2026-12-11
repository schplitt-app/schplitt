<script lang="ts">
	import ArrowRight from '@lucide/svelte/icons/arrow-right';
	import BellRing from '@lucide/svelte/icons/bell-ring';

	import { decimalsOf, type Currency } from '#lib/features/currencies/currencies.js';
	import { memberLabel, memberName, type Group } from '#lib/features/groups/groups.js';
	import { amountInput, formatMoney } from '#lib/features/money/money.js';
	import PayeeOptions from '#lib/features/payee/PayeeOptions.svelte';
	import { m } from '#lib/paraglide/messages.js';
	import { getLocale } from '#lib/paraglide/runtime.js';

	import { sortTransfers, type Balances, type Transfer } from './balances.js';
	import { agoOf, canRemind, remindedAt, type Reminder } from './reminders.js';

	let {
		group,
		balances,
		currencies,
		reminders,
		now,
		reminding,
		onrecord,
		onremind,
		rows = false
	}: {
		group: Group;
		balances: Balances;
		currencies: Currency[];
		/** The user's reminders of the last 24 hours. */
		reminders: Reminder[];
		now: Date;
		/** The member being reminded right now, if any. */
		reminding: string | null;
		/** Opens the payment form for the transfer. */
		onrecord: (transfer: Transfer) => void;
		/** Reminds the payer of a transfer to the user. */
		onremind: (transfer: Transfer) => void;
		/** Rows between lines instead of cards, for a list inside a card. */
		rows?: boolean;
	} = $props();

	const locale = getLocale();
	const relative = new Intl.RelativeTimeFormat(locale, { numeric: 'always' });
	const transfers = $derived(sortTransfers(balances.transfers, group.me));
	const decimals = $derived(decimalsOf(currencies, balances.currency));

	/** Whether the user pays `transfer` to a current member with an account (ADR 0011). */
	function paysAccount(transfer: Transfer): boolean {
		const to = group.members.find((member) => member.id === transfer.toMemberId);
		return transfer.fromMemberId === group.me && !!to && !to.placeholder && !to.removed;
	}

	function reminded(sentAt: Date): string {
		const { value, unit } = agoOf(sentAt, now);
		return m.reminder_sent_ago({ when: relative.format(value, unit) });
	}
</script>

<!-- In a narrow column, such as next to the entries, the buttons go below. -->
<ul class={['@container flex flex-col', rows ? 'divide-y divide-line' : 'gap-3']}>
	{#each transfers as transfer (`${transfer.fromMemberId}-${transfer.toMemberId}`)}
		{@const amount = formatMoney(transfer.amount, balances.currency, decimals, locale)}
		{@const sentAt = remindedAt(reminders, transfer.fromMemberId, now)}
		<li
			class={[
				'flex flex-wrap items-center gap-x-4 gap-y-3',
				rows ? 'py-4 first:pt-0 last:pb-0' : 'rounded-2xl border border-line bg-surface px-5 py-4'
			]}
		>
			<p class="flex min-w-0 flex-1 basis-full flex-wrap items-center gap-x-2 text-lg @lg:basis-0">
				<span class="font-semibold">{memberLabel(group, transfer.fromMemberId)}</span>
				<ArrowRight class="size-4 text-muted" aria-hidden="true" />
				<span class="sr-only">{m.transfer_pays()}</span>
				<span class="font-semibold">{memberLabel(group, transfer.toMemberId)}</span>
				<strong class="ml-auto font-bold tabular-nums">{amount}</strong>
			</p>
			<div class="flex flex-wrap items-center gap-3">
				{#if canRemind(group, transfer)}
					{#if sentAt}
						<span class="text-sm text-muted">{reminded(sentAt)}</span>
					{:else}
						<button
							type="button"
							class="btn-quiet border border-line"
							disabled={reminding !== null}
							aria-label={m.reminder_send_label({
								name: memberName(group, transfer.fromMemberId),
								amount
							})}
							onclick={() => onremind(transfer)}
						>
							<BellRing class="size-4" aria-hidden="true" />
							{m.reminder_send()}
						</button>
					{/if}
				{/if}
				<button
					type="button"
					class="btn-quiet border border-line"
					aria-label={m.transfer_record_label({
						from: memberName(group, transfer.fromMemberId),
						to: memberName(group, transfer.toMemberId),
						amount
					})}
					onclick={() => onrecord(transfer)}
				>
					{m.transfer_record()}
				</button>
			</div>
			{#if paysAccount(transfer)}
				<PayeeOptions
					groupId={group.id}
					memberId={transfer.toMemberId}
					name={memberName(group, transfer.toMemberId)}
					amount={amountInput(transfer.amount, decimals, locale)}
					amountText={amount}
				/>
			{/if}
		</li>
	{/each}
</ul>
