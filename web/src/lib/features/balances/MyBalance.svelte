<script lang="ts">
	import { resolve } from '$app/paths';
	import ChevronRight from '@lucide/svelte/icons/chevron-right';

	import { decimalsOf, type Currency } from '#lib/features/currencies/currencies.js';
	import type { Group } from '#lib/features/groups/groups.js';
	import { formatMoney } from '#lib/features/money/money.js';
	import { m } from '#lib/paraglide/messages.js';
	import { getLocale } from '#lib/paraglide/runtime.js';

	import { balanceOf, type Balances } from './balances.js';

	let {
		group,
		balances,
		currencies,
		link = true
	}: {
		group: Group;
		balances: Balances;
		currencies: Currency[];
		/** Leads to the balances tab; without, it only shows, as the first line of the balances' card. */
		link?: boolean;
	} = $props();

	const locale = getLocale();
	const amount = $derived(balanceOf(balances, group.me));
	const money = $derived(
		formatMoney(
			Math.abs(amount),
			balances.currency,
			decimalsOf(currencies, balances.currency),
			locale
		)
	);
</script>

{#snippet amountText()}
	<span class="min-w-0 flex-1 text-lg">
		{#if amount > 0}
			{m.my_balance_gets()}
			<strong class="font-bold text-gets tabular-nums">{money}</strong>
		{:else if amount < 0}
			{m.my_balance_owes()}
			<strong class="font-bold text-owes tabular-nums">{money}</strong>
		{:else}
			{m.my_balance_settled()}
		{/if}
	</span>
{/snippet}

{#if link}
	<a
		href={resolve('/(signed-in)/groups/[groupId]/balances', { groupId: group.id })}
		class="group flex min-h-16 items-center gap-4 rounded-2xl border border-line bg-surface px-5 py-4 hover:bg-sunken"
	>
		{@render amountText()}
		<span class="text-muted">{m.balances_show()}</span>
		<ChevronRight
			class="size-5 transition-transform group-hover:translate-x-0.5"
			aria-hidden="true"
		/>
	</a>
{:else}
	<p class="flex">{@render amountText()}</p>
{/if}
