<script lang="ts">
	import { untrack } from 'svelte';

	import { errorMessage } from '#lib/api/error-message.js';
	import { currencyLabel, type Currency } from '#lib/features/currencies/currencies.js';
	import { m } from '#lib/paraglide/messages.js';
	import { getLocale } from '#lib/paraglide/runtime.js';

	import { accessLevels, accessLabel, type AgentAccess } from '#lib/features/ai-apps/ai-access.js';
	import { isValidGroupName, updateGroup, type Group, type Permissions } from './groups.js';

	let {
		group,
		currencies,
		editable,
		onsaved
	}: {
		group: Group;
		currencies: Currency[];
		/** Owners change the settings; others see them. */
		editable: boolean;
		onsaved: () => Promise<void>;
	} = $props();

	const locale = getLocale();

	// The group the fields started from; changes are sent based on its
	// version. After saving, it is the group the server sent back.
	const initial = untrack(() => group);
	let base = $state(initial);
	let name = $state(initial.name);
	let baseCurrency = $state(initial.baseCurrency);
	let permissions: Permissions = $state({ ...initial.permissions });
	// Servers before 0.1.0-rc.11 don't know it; for them agents may do everything.
	let aiAccess: AgentAccess = $state(initial.aiAccess ?? 'editAll');
	const aiKnown = $derived(base.aiAccess != null);
	let touched = $state(false);
	let saving = $state(false);
	let error: string | null = $state(null);
	let saved = $state(false);

	const nameInvalid = $derived(touched && !isValidGroupName(name));

	const switches: { key: keyof Permissions; label: () => string; hint: () => string }[] = [
		{ key: 'membersCanInvite', label: m.permission_invite, hint: m.permission_invite_hint },
		{
			key: 'membersCanManageMembers',
			label: m.permission_manage_members,
			hint: m.permission_manage_members_hint
		},
		{
			key: 'membersCanEditAllEntries',
			label: m.permission_edit_all,
			hint: m.permission_edit_all_hint
		}
	];

	function changedPermissions(): boolean {
		return switches.some(({ key }) => permissions[key] !== base.permissions[key]);
	}

	function isDirty(): boolean {
		return (
			name.trim() !== base.name ||
			baseCurrency !== base.baseCurrency ||
			changedPermissions() ||
			aiAccess !== (base.aiAccess ?? 'editAll')
		);
	}

	// Someone changed the group meanwhile: show the new state, unless the
	// user is changing it too. Then saving answers with a version conflict
	// instead of overwriting the other change.
	$effect(() => {
		const latest = group;
		untrack(() => {
			if (latest.version <= base.version || saving || isDirty()) return;
			base = latest;
			name = latest.name;
			baseCurrency = latest.baseCurrency;
			permissions = { ...latest.permissions };
			aiAccess = latest.aiAccess ?? 'editAll';
		});
	});

	async function submit(event: SubmitEvent) {
		event.preventDefault();
		touched = true;
		if (!isValidGroupName(name) || saving) return;
		const change = {
			name: name.trim() !== base.name ? name : undefined,
			baseCurrency: baseCurrency !== base.baseCurrency ? baseCurrency : undefined,
			permissions: changedPermissions() ? permissions : undefined,
			aiAccess: aiAccess !== (base.aiAccess ?? 'editAll') ? aiAccess : undefined
		};
		saving = true;
		error = null;
		saved = false;
		try {
			base = await updateGroup(base, change);
			saved = true;
			await onsaved();
		} catch (cause) {
			error = errorMessage(cause);
		} finally {
			saving = false;
		}
	}
</script>

<form class="flex flex-col gap-5" onsubmit={submit} novalidate>
	{#if !editable}
		<p class="rounded-lg bg-sunken px-4 py-3 text-sm">{m.settings_read_only()}</p>
	{/if}

	<fieldset class="flex flex-col gap-5" disabled={!editable}>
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

		<fieldset class="flex flex-col gap-3">
			<legend class="mb-1 font-semibold">{m.settings_permissions()}</legend>
			<p class="text-sm text-muted">{m.settings_permissions_hint()}</p>
			{#each switches as option (option.key)}
				<label class="flex items-start gap-3">
					<input
						type="checkbox"
						class="mt-1 size-5 shrink-0 accent-accent"
						bind:checked={permissions[option.key]}
						aria-describedby="permission-{option.key}-hint"
					/>
					<span>
						<span class="block">{option.label()}</span>
						<span id="permission-{option.key}-hint" class="block text-sm text-muted"
							>{option.hint()}</span
						>
					</span>
				</label>
			{/each}
		</fieldset>

		{#if aiKnown}
			<div class="flex flex-col gap-1.5">
				<label for="settings-ai-access" class="font-semibold">{m.settings_ai_access()}</label>
				<select
					id="settings-ai-access"
					class="field"
					bind:value={aiAccess}
					aria-describedby="settings-ai-access-hint"
				>
					{#each accessLevels as level (level)}
						<option value={level}>{accessLabel(level)}</option>
					{/each}
				</select>
				<p id="settings-ai-access-hint" class="text-sm text-muted">
					{m.settings_ai_access_hint()}
				</p>
			</div>
		{/if}
	</fieldset>

	{#if error}
		<p role="alert" class="rounded-lg border border-danger/40 px-4 py-3 text-danger">{error}</p>
	{/if}

	{#if editable}
		<div class="flex items-center justify-end gap-4">
			<p class="text-muted" aria-live="polite">{saved ? m.settings_saved() : ''}</p>
			<button type="submit" class="btn-primary" disabled={saving}>{m.save()}</button>
		</div>
	{/if}
</form>
