<script lang="ts">
	import { isIsoDate, shortDate } from '#lib/features/entries/dates.js';
	import { decimalsOf, type Currency } from '#lib/features/currencies/currencies.js';
	import { convert, formatMoney, parseRate, rateInput } from '#lib/features/money/money.js';
	import { m } from '#lib/paraglide/messages.js';
	import { getLocale } from '#lib/paraglide/runtime.js';

	import { getExchangeRate, needsTypedRate, type EcbLookup } from './exchange-rates.js';

	let {
		from,
		to,
		date,
		amount,
		currencies,
		idPrefix,
		manual = $bindable(),
		text = $bindable(),
		ecb = $bindable(),
		showErrors
	}: {
		/** The entry's currency. */
		from: string;
		/** The group's base currency. */
		to: string;
		date: string;
		/** The entry's amount in minor units, if valid, for the preview. */
		amount: number | null;
		currencies: Currency[];
		idPrefix: string;
		manual: boolean;
		text: string;
		ecb: EcbLookup;
		showErrors: boolean;
	} = $props();

	const locale = getLocale();

	// Asks for the ECB rate whenever currency or day change; a late answer
	// for an earlier choice is dropped.
	$effect(() => {
		if (from === to || !isIsoDate(date)) {
			ecb = { status: 'idle' };
			return;
		}
		let current = true;
		ecb = { status: 'loading' };
		getExchangeRate(from, to, date).then(
			(rate) => {
				if (current) ecb = rate ? { status: 'found', rate } : { status: 'none' };
			},
			() => {
				if (current) ecb = { status: 'failed' };
			}
		);
		return () => {
			current = false;
		};
	});

	const typed = $derived(needsTypedRate({ manual, ecb }));
	const parsed = $derived(parseRate(text));
	const rate = $derived(typed ? parsed : ecb.status === 'found' ? ecb.rate.rate : null);
	const converted = $derived(
		amount !== null && rate !== null
			? formatMoney(
					convert(amount, rate, decimalsOf(currencies, from), decimalsOf(currencies, to)),
					to,
					decimalsOf(currencies, to),
					locale
				)
			: null
	);
	const invalid = $derived(typed && parsed === null && (showErrors || text !== ''));
</script>

{#if from !== to}
	<div class="flex flex-col gap-2 rounded-xl bg-sunken p-4 text-sm">
		{#if ecb.status === 'loading'}
			<p class="text-muted">{m.rate_loading()}</p>
		{:else if ecb.status === 'found'}
			<p>
				{m.rate_ecb({
					date: shortDate(ecb.rate.publishedOn, locale),
					from,
					rate: rateInput(ecb.rate.rate, locale),
					to
				})}
			</p>
		{:else if ecb.status === 'none'}
			<p>{m.rate_unavailable()}</p>
		{:else if ecb.status === 'failed'}
			<p>{m.rate_failed()}</p>
		{/if}

		{#if ecb.status === 'found' || ecb.status === 'loading'}
			<label class="flex min-h-11 items-center gap-3">
				<input type="checkbox" class="size-5 accent-accent" bind:checked={manual} />
				{m.rate_manual()}
			</label>
		{/if}

		{#if typed}
			<div class="flex flex-col gap-1.5">
				<label for="{idPrefix}-rate" class="font-semibold">{m.rate_label({ from, to })}</label>
				<input
					id="{idPrefix}-rate"
					class="field"
					inputmode="decimal"
					autocomplete="off"
					bind:value={text}
					aria-invalid={invalid}
					aria-describedby={invalid ? `${idPrefix}-rate-error` : undefined}
				/>
				{#if invalid}
					<p id="{idPrefix}-rate-error" class="text-danger">{m.rate_invalid()}</p>
				{/if}
			</div>
		{/if}

		{#if converted}
			<p class="font-semibold" aria-live="polite">{m.rate_converted({ amount: converted })}</p>
		{/if}
	</div>
{/if}
