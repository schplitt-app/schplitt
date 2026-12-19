<script lang="ts">
	import { untrack } from 'svelte';

	import { errorMessage } from '#lib/api/error-message.js';
	import { currencyLabel, type Currency } from '#lib/features/currencies/currencies.js';
	import FormFooter from '#lib/features/settings/FormFooter.svelte';
	import { m } from '#lib/paraglide/messages.js';
	import { getLocale } from '#lib/paraglide/runtime.js';

	import { isValidGroupName, updateGroup, type Group } from './groups.js';

	let {
		group,
		currencies,
		onsaved,
		oncancel
	}: {
		group: Group;
		currencies: Currency[];
		onsaved: () => Promise<void>;
		oncancel: () => void;
	} = $props();

	const locale = getLocale();

	// The group the fields started from; changes are sent based on its
	// version, so a change someone made meanwhile is not overwritten but
	// answered with a conflict.
	const base = untrack(() => group);
	let name = $state(base.name);
	let baseCurrency = $state(base.baseCurrency);
	let touched = $state(false);
	let saving = $state(false);
	let error: string | null = $state(null);

	const nameInvalid = $derived(touched && !isValidGroupName(name));

	async function submit(event: SubmitEvent) {
		event.preventDefault();
		touched = true;
		if (!isValidGroupName(name) || saving) return;
		const change = {
			name: name.trim() !== base.name ? name : undefined,
			baseCurrency: baseCurrency !== base.baseCurrency ? baseCurrency : undefined
		};
		if (change.name === undefined && change.baseCurrency === undefined) {
			oncancel();
			return;
		}
		saving = true;
		error = null;
		try {
			await updateGroup(base, change);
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
		<label for="settings-name" class="font-semibold">{m.group_name()}</label>
		<input
			id="settings-name"
			class="field"
			bind:value={name}
			onblur={() => (touched = true)}
			autocomplete="off"
			required
			aria-invalid={nameInvalid}
			aria-describedby={nameInvalid ? 'settings-name-error' : undefined}
		/>
		{#if nameInvalid}
			<p id="settings-name-error" class="text-sm text-danger">{m.group_name_invalid()}</p>
		{/if}
	</div>

	<div class="flex flex-col gap-1.5">
		<label for="settings-currency" class="font-semibold">{m.group_base_currency()}</label>
		<select
			id="settings-currency"
			class="field"
			bind:value={baseCurrency}
			aria-describedby="settings-currency-hint"
		>
			{#each currencies as currency (currency.code)}
				<option value={currency.code}>{currencyLabel(currency.code, locale)}</option>
			{:else}
				<option value={baseCurrency}>{currencyLabel(baseCurrency, locale)}</option>
			{/each}
		</select>
		<p id="settings-currency-hint" class="text-sm text-muted">{m.settings_currency_hint()}</p>
	</div>

	<FormFooter {error} {saving} {oncancel} />
</form>
