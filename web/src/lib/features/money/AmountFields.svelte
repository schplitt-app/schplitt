<script lang="ts">
	import { currencyLabel, type Currency } from '#lib/features/currencies/currencies.js';
	import { m } from '#lib/paraglide/messages.js';
	import { getLocale } from '#lib/paraglide/runtime.js';

	let {
		idPrefix,
		currencies,
		amountText = $bindable(),
		currency = $bindable(),
		invalid
	}: {
		idPrefix: string;
		currencies: Currency[];
		amountText: string;
		currency: string;
		invalid: boolean;
	} = $props();

	const locale = getLocale();
</script>

<div class="grid grid-cols-[minmax(0,1fr)_minmax(0,1fr)] gap-3">
	<div class="flex flex-col gap-1.5">
		<label for="{idPrefix}-amount" class="font-semibold">{m.amount()}</label>
		<input
			id="{idPrefix}-amount"
			class="field text-right text-lg font-semibold tabular-nums"
			inputmode="decimal"
			autocomplete="off"
			bind:value={amountText}
			aria-invalid={invalid}
			aria-describedby={invalid ? `${idPrefix}-amount-error` : undefined}
		/>
	</div>
	<div class="flex flex-col gap-1.5">
		<label for="{idPrefix}-currency" class="font-semibold">{m.currency()}</label>
		<select id="{idPrefix}-currency" class="field" bind:value={currency}>
			{#each currencies as option (option.code)}
				<option value={option.code}>{currencyLabel(option.code, locale)}</option>
			{/each}
		</select>
	</div>
	{#if invalid}
		<p id="{idPrefix}-amount-error" class="col-span-2 text-sm text-danger">{m.amount_invalid()}</p>
	{/if}
</div>
