<script lang="ts">
	import { Dialog } from 'bits-ui';
	import Plus from '@lucide/svelte/icons/plus';
	import X from '@lucide/svelte/icons/x';

	import { errorMessage } from '#lib/api/error-message.js';
	import { currencyLabel, listCurrencies } from '#lib/features/currencies/currencies.js';
	import { m } from '#lib/paraglide/messages.js';
	import { getLocale } from '#lib/paraglide/runtime.js';

	import { createGroup, isValidGroupName, type Group } from './groups.js';

	let {
		defaultCurrency,
		oncreated
	}: {
		/** Preselected base currency: the user's default. */
		defaultCurrency: string;
		oncreated: (group: Group) => void;
	} = $props();

	let open = $state(false);
	let name = $state('');
	let baseCurrency = $state('');
	let nameTouched = $state(false);
	let saving = $state(false);
	let error: string | null = $state(null);

	const nameInvalid = $derived(nameTouched && !isValidGroupName(name));
	const locale = getLocale();
	let currencies: ReturnType<typeof listCurrencies> | undefined = $state();

	function reset() {
		name = '';
		baseCurrency = defaultCurrency;
		nameTouched = false;
		error = null;
		// Cached after the first success; asks again after a failure.
		currencies = listCurrencies();
	}

	async function submit(event: SubmitEvent) {
		event.preventDefault();
		nameTouched = true;
		if (!isValidGroupName(name) || saving) {
			return;
		}
		saving = true;
		error = null;
		try {
			const group = await createGroup(name, baseCurrency);
			open = false;
			oncreated(group);
		} catch (cause) {
			error = errorMessage(cause);
		} finally {
			saving = false;
		}
	}
</script>

<Dialog.Root
	bind:open
	onOpenChange={(isOpen) => {
		if (isOpen) reset();
	}}
>
	<Dialog.Trigger class="btn-primary">
		<Plus class="size-5" aria-hidden="true" />
		{m.group_create()}
	</Dialog.Trigger>
	<Dialog.Portal>
		<Dialog.Overlay class="fixed inset-0 z-40 bg-black/40" />
		<Dialog.Content
			class="fixed inset-x-0 bottom-0 z-50 max-h-[90dvh] overflow-y-auto rounded-t-2xl border border-line bg-surface p-6 shadow-xl sm:inset-auto sm:top-1/2 sm:left-1/2 sm:w-full sm:max-w-md sm:-translate-x-1/2 sm:-translate-y-1/2 sm:rounded-2xl"
		>
			<div class="flex items-start justify-between gap-4">
				<Dialog.Title level={2} class="text-2xl font-bold">{m.group_create_title()}</Dialog.Title>
				<Dialog.Close class="btn-quiet -mt-2 -mr-3 size-11 px-0" aria-label={m.close()}>
					<X class="size-5" aria-hidden="true" />
				</Dialog.Close>
			</div>
			<Dialog.Description class="mt-1 text-muted">{m.group_create_description()}</Dialog.Description
			>

			<form class="mt-6 flex flex-col gap-5" onsubmit={submit} novalidate>
				<div class="flex flex-col gap-1.5">
					<label for="group-name" class="font-semibold">{m.group_name()}</label>
					<input
						id="group-name"
						class="field"
						bind:value={name}
						onblur={() => (nameTouched = true)}
						placeholder={m.group_name_placeholder()}
						autocomplete="off"
						required
						aria-invalid={nameInvalid}
						aria-describedby={nameInvalid ? 'group-name-error' : undefined}
					/>
					{#if nameInvalid}
						<p id="group-name-error" class="text-sm text-danger">{m.group_name_invalid()}</p>
					{/if}
				</div>

				<div class="flex flex-col gap-1.5">
					<label for="group-currency" class="font-semibold">{m.group_base_currency()}</label>
					<select
						id="group-currency"
						class="field"
						bind:value={baseCurrency}
						aria-describedby="group-currency-hint"
					>
						{#await currencies}
							<option value={baseCurrency}>{currencyLabel(baseCurrency, locale)}</option>
						{:then list}
							{#each list ?? [] as currency (currency.code)}
								<option value={currency.code}>{currencyLabel(currency.code, locale)}</option>
							{:else}
								<option value={baseCurrency}>{currencyLabel(baseCurrency, locale)}</option>
							{/each}
						{:catch}
							<option value={baseCurrency}>{currencyLabel(baseCurrency, locale)}</option>
						{/await}
					</select>
					<p id="group-currency-hint" class="text-sm text-muted">
						{m.group_base_currency_hint()}
					</p>
				</div>

				{#if error}
					<p role="alert" class="rounded-lg border border-danger/40 px-4 py-3 text-danger">
						{error}
					</p>
				{/if}

				<div class="flex flex-col-reverse gap-2 sm:flex-row sm:justify-end">
					<Dialog.Close type="button" class="btn-quiet">{m.cancel()}</Dialog.Close>
					<button type="submit" class="btn-primary" disabled={saving}>
						{m.group_create_submit()}
					</button>
				</div>
			</form>
		</Dialog.Content>
	</Dialog.Portal>
</Dialog.Root>
