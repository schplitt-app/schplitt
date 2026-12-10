<script lang="ts">
	import { onMount } from 'svelte';

	import {
		decimalsOf,
		listCurrencies,
		type Currency
	} from '#lib/features/currencies/currencies.js';
	import { formatMoney } from '#lib/features/money/money.js';
	import { m } from '#lib/paraglide/messages.js';
	import { getLocale } from '#lib/paraglide/runtime.js';

	let {
		balance,
		currency
	}: {
		/**
		 * The user's own balance in minor units: positive if they get money.
		 * Servers before 0.1.0-rc.10 do not send it; then nothing shows.
		 */
		balance: number | null | undefined;
		currency: string;
	} = $props();

	const locale = getLocale();

	/** The server's currencies, for their ISO 4217 minor units. */
	let currencies: Currency[] | null = $state(null);

	onMount(() => {
		listCurrencies()
			.then((list) => (currencies = list))
			.catch(() => {});
	});

	const amount = $derived(
		balance == null || currencies === null
			? null
			: formatMoney(Math.abs(balance), currency, decimalsOf(currencies, currency), locale)
	);
</script>

{#if balance != null && amount !== null}
	{#if balance > 0}
		<span class="text-sm text-gets tabular-nums">{m.group_you_get({ amount })}</span>
	{:else if balance < 0}
		<span class="text-sm text-owes tabular-nums">{m.group_you_owe({ amount })}</span>
	{:else}
		<span class="text-sm text-muted">{m.group_settled()}</span>
	{/if}
{/if}
