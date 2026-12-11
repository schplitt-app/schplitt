<script lang="ts">
	import Check from '@lucide/svelte/icons/check';
	import Copy from '@lucide/svelte/icons/copy';
	import ExternalLink from '@lucide/svelte/icons/external-link';
	import { onMount } from 'svelte';

	import { errorMessage } from '#lib/api/error-message.js';
	import { m } from '#lib/paraglide/messages.js';

	import { fetchPaymentDetails, formatIban, type PaymentDetails } from './payee.js';

	let {
		groupId,
		memberId,
		name,
		amount,
		amountText
	}: {
		groupId: string;
		/** Who gets the money. */
		memberId: string;
		name: string;
		/** The open amount as a plain number, e.g. "12.50", to paste. */
		amount: string;
		/** The open amount with its currency, as shown. */
		amountText: string;
	} = $props();

	// Fetched when shown and kept only here (ADR 0011).
	let details: PaymentDetails | null = $state(null);
	/** Why they could not be loaded, if they could not. */
	let failure: string | null = $state(null);
	let copied: string | null = $state(null);
	let failed = $state(false);
	let timer: ReturnType<typeof setTimeout> | undefined;

	onMount(() => {
		fetchPaymentDetails(groupId, memberId)
			.then((found) => (details = found))
			// fetch throws a TypeError when there is no connection.
			.catch(
				(cause) => (failure = cause instanceof TypeError ? m.payee_offline() : errorMessage(cause))
			);
		return () => clearTimeout(timer);
	});

	async function copy(what: string, text: string) {
		failed = false;
		try {
			await navigator.clipboard.writeText(text);
			copied = what;
			clearTimeout(timer);
			timer = setTimeout(() => (copied = null), 2000);
		} catch {
			failed = true;
		}
	}
</script>

{#snippet copyButton(what: string, label: string, text: string)}
	<button type="button" class="btn-quiet border border-line" onclick={() => copy(what, text)}>
		{#if copied === what}
			<Check class="size-4" aria-hidden="true" />
			{m.payee_copied()}
		{:else}
			<Copy class="size-4" aria-hidden="true" />
			{label}
		{/if}
	</button>
{/snippet}

{#if failure}
	<p class="basis-full text-sm text-muted">{failure}</p>
{:else if details}
	<section class="basis-full rounded-xl bg-sunken px-4 py-3" aria-label={m.payee_of({ name })}>
		<p class="text-sm font-semibold">{m.payee_of({ name })}</p>
		<dl class="mt-2 flex flex-col gap-1 text-sm">
			{#if details.iban}
				<div class="flex flex-wrap gap-x-2">
					<dt class="text-muted">{m.payee_iban()}</dt>
					<dd class="font-mono break-all">{formatIban(details.iban)}</dd>
				</div>
				{#if details.accountHolder}
					<div><dd>{m.payee_holder_line({ name: details.accountHolder })}</dd></div>
				{/if}
			{/if}
			{#if details.wero}
				<div class="flex flex-wrap gap-x-2">
					<dt class="text-muted">{m.payee_wero()}</dt>
					<dd class="break-all">{details.wero}</dd>
				</div>
			{/if}
		</dl>
		<div class="mt-3 flex flex-wrap gap-2">
			{#if details.paypalMeLink}
				<!-- Schplitt builds the link from the name: never another address. -->
				<!-- An address outside the app: resolve() is for routes. -->
				<!-- eslint-disable svelte/no-navigation-without-resolve -->
				<a
					class="btn-quiet border border-line"
					href={details.paypalMeLink}
					target="_blank"
					rel="noopener noreferrer"
				>
					<ExternalLink class="size-4" aria-hidden="true" />
					{m.payee_pay_paypal()}
				</a>
				<!-- eslint-enable svelte/no-navigation-without-resolve -->
			{/if}
			{#if details.iban}
				{@render copyButton('iban', m.payee_copy_iban(), details.iban)}
			{/if}
			{#if details.wero}
				{@render copyButton('wero', m.payee_copy_wero(), details.wero)}
			{/if}
			{@render copyButton('amount', `${m.payee_copy_amount()} (${amountText})`, amount)}
		</div>
		{#if failed}
			<p role="alert" class="mt-2 text-sm text-danger">{m.payee_copy_failed()}</p>
		{/if}
	</section>
{/if}
