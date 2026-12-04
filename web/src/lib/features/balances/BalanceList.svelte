<script lang="ts">
	import { decimalsOf, type Currency } from '#lib/features/currencies/currencies.js';
	import { memberLabel, type Group } from '#lib/features/groups/groups.js';
	import { formatMoney } from '#lib/features/money/money.js';
	import { m } from '#lib/paraglide/messages.js';
	import { getLocale } from '#lib/paraglide/runtime.js';

	import { balanceRows, type Balances } from './balances.js';

	let {
		group,
		balances,
		currencies
	}: { group: Group; balances: Balances; currencies: Currency[] } = $props();

	const locale = getLocale();
	const rows = $derived(balanceRows(group, balances, locale));
	const decimals = $derived(decimalsOf(currencies, balances.currency));

	function money(amount: number): string {
		return formatMoney(Math.abs(amount), balances.currency, decimals, locale);
	}
</script>

<ul class="divide-y divide-line border-y border-line">
	{#each rows as row (row.memberId)}
		<li class="flex min-h-14 flex-wrap items-center justify-between gap-x-4 gap-y-1 py-2">
			<span class="min-w-0 truncate text-lg">{memberLabel(group, row.memberId)}</span>
			{#if row.amount > 0}
				<span class="text-gets">
					{m.balance_gets()} <strong class="font-bold tabular-nums">{money(row.amount)}</strong>
				</span>
			{:else if row.amount < 0}
				<span class="text-owes">
					{m.balance_owes()} <strong class="font-bold tabular-nums">{money(row.amount)}</strong>
				</span>
			{:else}
				<span class="text-muted">{m.balance_settled()}</span>
			{/if}
		</li>
	{/each}
</ul>
