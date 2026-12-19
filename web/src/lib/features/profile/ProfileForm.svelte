<script lang="ts">
	import { untrack } from 'svelte';

	import { errorMessage } from '#lib/api/error-message.js';
	import { currencyLabel, type Currency } from '#lib/features/currencies/currencies.js';
	import type { CurrentUser } from '#lib/features/session/current-user.js';
	import FormFooter from '#lib/features/settings/FormFooter.svelte';
	import { m } from '#lib/paraglide/messages.js';
	import { getLocale } from '#lib/paraglide/runtime.js';

	import { isValidDisplayName, updateProfile } from './profile.js';

	let {
		user,
		currencies,
		onsaved,
		oncancel
	}: {
		user: CurrentUser;
		currencies: Currency[];
		onsaved: () => Promise<void>;
		oncancel: () => void;
	} = $props();

	const locale = getLocale();

	/** The profile the fields started from. */
	const base = untrack(() => user);
	let displayName = $state(base.displayName);
	let defaultCurrency = $state(base.defaultCurrency);
	let touched = $state(false);
	let saving = $state(false);
	let error: string | null = $state(null);

	const nameInvalid = $derived(touched && !isValidDisplayName(displayName));

	async function submit(event: SubmitEvent) {
		event.preventDefault();
		touched = true;
		if (!isValidDisplayName(displayName) || saving) return;
		const change = {
			// Normalised as the server stores it, so a name that only looks
			// different is no change.
			displayName:
				displayName.trim().normalize('NFC') !== base.displayName ? displayName : undefined,
			defaultCurrency: defaultCurrency !== base.defaultCurrency ? defaultCurrency : undefined
		};
		saving = true;
		error = null;
		try {
			await updateProfile(change);
			await onsaved();
		} catch (cause) {
			error = errorMessage(cause);
		} finally {
			saving = false;
		}
	}
</script>

<form class="flex flex-col gap-5" onsubmit={submit} novalidate>
	<div class="flex flex-col gap-1.5">
		<label for="profile-name" class="font-semibold">{m.profile_name()}</label>
		<input
			id="profile-name"
			class="field"
			bind:value={displayName}
			onblur={() => (touched = true)}
			autocomplete="name"
			required
			aria-invalid={nameInvalid}
			aria-describedby={nameInvalid ? 'profile-name-error' : 'profile-name-hint'}
		/>
		{#if nameInvalid}
			<p id="profile-name-error" class="text-sm text-danger">{m.group_name_invalid()}</p>
		{:else}
			<p id="profile-name-hint" class="text-sm text-muted">{m.profile_name_hint()}</p>
		{/if}
	</div>

	<div class="flex flex-col gap-1.5">
		<span id="profile-email-label" class="font-semibold">{m.profile_email()}</span>
		<p aria-labelledby="profile-email-label" class="break-all">
			{base.email ?? m.profile_email_none()}
		</p>
		<p class="text-sm text-muted">{m.profile_email_hint()}</p>
	</div>

	<div class="flex flex-col gap-1.5">
		<label for="profile-currency" class="font-semibold">{m.profile_currency()}</label>
		<select
			id="profile-currency"
			class="field"
			bind:value={defaultCurrency}
			aria-describedby="profile-currency-hint"
		>
			{#each currencies as currency (currency.code)}
				<option value={currency.code}>{currencyLabel(currency.code, locale)}</option>
			{:else}
				<option value={defaultCurrency}>{currencyLabel(defaultCurrency, locale)}</option>
			{/each}
		</select>
		<p id="profile-currency-hint" class="text-sm text-muted">{m.profile_currency_hint()}</p>
	</div>

	<FormFooter {error} {saving} {oncancel} />
</form>
