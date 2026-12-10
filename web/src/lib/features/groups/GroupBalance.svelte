<script lang="ts">
	import { formatMoney } from '#lib/features/money/money.js';
	import { m } from '#lib/paraglide/messages.js';
	import { getLocale } from '#lib/paraglide/runtime.js';

	let {
		balance,
		currency
	}: {
		/** The user's own balance in minor units: positive if they get money. */
		balance: number;
		currency: string;
	} = $props();

	const locale = getLocale();

	/**
	 * The currency's minor units as the browser knows them (ISO 4217); the
	 * list of groups has no currency list at hand.
	 */
	const decimals = $derived(
		new Intl.NumberFormat('en', { style: 'currency', currency }).resolvedOptions()
			.maximumFractionDigits ?? 2
	);
	const amount = $derived(formatMoney(Math.abs(balance), currency, decimals, locale));
</script>

{#if balance > 0}
	<span class="text-sm text-gets tabular-nums">{m.group_you_get({ amount })}</span>
{:else if balance < 0}
	<span class="text-sm text-owes tabular-nums">{m.group_you_owe({ amount })}</span>
{:else}
	<span class="text-sm text-muted">{m.group_settled()}</span>
{/if}
