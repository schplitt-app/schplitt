<script lang="ts">
	import ExternalLink from '@lucide/svelte/icons/external-link';
	import { untrack } from 'svelte';

	import { errorMessage } from '#lib/api/error-message.js';
	import { m } from '#lib/paraglide/messages.js';

	import {
		formatIban,
		normalizeIban,
		normalizeWero,
		paypalMeLink,
		paypalMeName,
		savePaymentDetails,
		type PaymentDetails
	} from './payee.js';

	let {
		details,
		onsaved
	}: {
		/** What the user saved, as `GET /me` sent it. */
		details: PaymentDetails;
		onsaved: () => Promise<void>;
	} = $props();

	let paypalMe = $state(untrack(() => details.paypalMe ?? ''));
	let iban = $state(untrack(() => (details.iban ? formatIban(details.iban) : '')));
	let accountHolder = $state(untrack(() => details.accountHolder ?? ''));
	let wero = $state(untrack(() => details.wero ?? ''));
	let touched = $state(false);
	let saving = $state(false);
	let error: string | null = $state(null);
	let saved = $state(false);

	const blank = (text: string) => text.trim() === '';
	const paypalName = $derived(blank(paypalMe) ? null : paypalMeName(paypalMe));
	const paypalInvalid = $derived(touched && !blank(paypalMe) && paypalName === null);
	const ibanInvalid = $derived(touched && !blank(iban) && normalizeIban(iban) === null);
	const holderInvalid = $derived(
		touched &&
			!blank(accountHolder) &&
			([...accountHolder.trim().normalize('NFC')].length > 70 || blank(iban))
	);
	const weroInvalid = $derived(touched && !blank(wero) && normalizeWero(wero) === null);

	async function submit(event: SubmitEvent) {
		event.preventDefault();
		touched = true;
		if (paypalInvalid || ibanInvalid || holderInvalid || weroInvalid || saving) return;
		saving = true;
		error = null;
		saved = false;
		try {
			const user = await savePaymentDetails({
				paypalMe: blank(paypalMe) ? null : paypalMe,
				iban: blank(iban) ? null : iban,
				accountHolder: blank(accountHolder) ? null : accountHolder,
				wero: blank(wero) ? null : wero
			});
			const stored = user.paymentDetails;
			// As the server keeps them: the name only, the IBAN in groups.
			paypalMe = stored?.paypalMe ?? '';
			iban = stored?.iban ? formatIban(stored.iban) : '';
			accountHolder = stored?.accountHolder ?? '';
			wero = stored?.wero ?? '';
			saved = true;
			await onsaved();
		} catch (cause) {
			error = errorMessage(cause);
		} finally {
			saving = false;
		}
	}
</script>

<form class="flex flex-col gap-5" onsubmit={submit} oninput={() => (saved = false)} novalidate>
	<div class="flex flex-col gap-1.5">
		<label for="payee-paypal" class="font-semibold">{m.payee_paypal()}</label>
		<input
			id="payee-paypal"
			class="field"
			bind:value={paypalMe}
			autocomplete="off"
			spellcheck="false"
			aria-invalid={paypalInvalid}
			aria-describedby="payee-paypal-hint"
		/>
		<p id="payee-paypal-hint" class={['text-sm', paypalInvalid ? 'text-danger' : 'text-muted']}>
			{paypalInvalid ? m.payee_paypal_invalid() : m.payee_paypal_hint()}
		</p>
		{#if paypalName}
			{@const link = paypalMeLink(paypalName)}
			<!-- Schplitt cannot tell whether the name exists: one look shows it. -->
			<!-- An address outside the app: resolve() is for routes. -->
			<!-- eslint-disable svelte/no-navigation-without-resolve -->
			<a
				class="inline-flex items-center gap-1.5 self-start text-sm font-semibold text-accent underline"
				href={link}
				target="_blank"
				rel="noopener noreferrer"
			>
				{m.payee_paypal_check({ link: link.replace('https://', '') })}
				<ExternalLink class="size-4" aria-hidden="true" />
			</a>
			<!-- eslint-enable svelte/no-navigation-without-resolve -->
		{/if}
	</div>

	<div class="flex flex-col gap-1.5">
		<label for="payee-iban" class="font-semibold">{m.payee_iban()}</label>
		<input
			id="payee-iban"
			class="field font-mono"
			bind:value={iban}
			autocomplete="off"
			spellcheck="false"
			aria-invalid={ibanInvalid}
			aria-describedby={ibanInvalid ? 'payee-iban-error' : undefined}
		/>
		{#if ibanInvalid}
			<p id="payee-iban-error" class="text-sm text-danger">{m.payee_iban_invalid()}</p>
		{/if}
	</div>

	<div class="flex flex-col gap-1.5">
		<label for="payee-holder" class="font-semibold">{m.payee_holder()}</label>
		<input
			id="payee-holder"
			class="field"
			bind:value={accountHolder}
			autocomplete="off"
			aria-invalid={holderInvalid}
			aria-describedby="payee-holder-hint"
		/>
		<p id="payee-holder-hint" class={['text-sm', holderInvalid ? 'text-danger' : 'text-muted']}>
			{#if holderInvalid}
				{blank(iban) ? m.payee_holder_without_iban() : m.payee_holder_invalid()}
			{:else}
				{m.payee_holder_hint()}
			{/if}
		</p>
	</div>

	<div class="flex flex-col gap-1.5">
		<label for="payee-wero" class="font-semibold">{m.payee_wero()}</label>
		<input
			id="payee-wero"
			class="field"
			bind:value={wero}
			autocomplete="off"
			spellcheck="false"
			aria-invalid={weroInvalid}
			aria-describedby="payee-wero-hint"
		/>
		<p id="payee-wero-hint" class={['text-sm', weroInvalid ? 'text-danger' : 'text-muted']}>
			{weroInvalid ? m.payee_wero_invalid() : m.payee_wero_hint()}
		</p>
	</div>

	{#if error}
		<p role="alert" class="rounded-lg border border-danger/40 px-4 py-3 text-danger">{error}</p>
	{/if}

	<div class="flex items-center justify-end gap-4">
		<p class="text-muted" aria-live="polite">{saved ? m.settings_saved() : ''}</p>
		<button type="submit" class="btn-primary" disabled={saving} aria-label={m.payee_save_label()}
			>{m.save()}</button
		>
	</div>
</form>
