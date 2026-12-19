<script lang="ts">
	import { untrack } from 'svelte';

	import { errorMessage } from '#lib/api/error-message.js';
	import { accessLabel, type AgentAccess } from '#lib/features/ai-apps/ai-access.js';
	import AgentAccessSlider from '#lib/features/ai-apps/AgentAccessSlider.svelte';
	import { m } from '#lib/paraglide/messages.js';

	import { updateGroup, type Group, type Permissions } from './groups.js';

	let {
		group,
		editable,
		onchanged
	}: {
		group: Group;
		/** Owners change the settings; others see them. */
		editable: boolean;
		/** Loads the group again, also after a change failed. */
		onchanged: () => Promise<void>;
	} = $props();

	// The group as the server has it, as far as known here. Not shown
	// itself: the fields below are ahead of it while a change is on its way.
	let latest = untrack(() => group);
	let permissions: Permissions = $state(untrack(() => ({ ...group.permissions })));
	// Servers before 0.1.0-rc.11 don't know it; read it as the default.
	let aiAccess: AgentAccess = $state(untrack(() => group.aiAccess ?? 'add'));
	let error: string | null = $state(null);
	let saved = $state(false);

	/** Changes go out one by one, each based on the version the last one made. */
	let queue: Promise<void> = Promise.resolve();
	let waiting = 0;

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

	function show(current: Group) {
		permissions = { ...current.permissions };
		aiAccess = current.aiAccess ?? 'add';
	}

	// Someone changed the group meanwhile: show the new state, unless
	// changes made here are still on their way.
	$effect(() => {
		const current = group;
		untrack(() => {
			if (current.version <= latest.version || waiting > 0) return;
			latest = current;
			show(current);
		});
	});

	function change(next: (current: Group) => Parameters<typeof updateGroup>[1]) {
		waiting += 1;
		error = null;
		saved = false;
		queue = queue.then(async () => {
			let failed = false;
			try {
				latest = await updateGroup(latest, next(latest));
			} catch (cause) {
				failed = true;
				error = errorMessage(cause);
			}
			try {
				await onchanged();
			} catch {
				// Without a newer state, the one known here is shown below.
			}
			waiting -= 1;
			if (group.version > latest.version) latest = group;
			if (waiting > 0) return;
			show(latest);
			saved = !failed && error === null;
		});
	}

	function setPermission(key: keyof Permissions, allowed: boolean) {
		change((current) => ({ permissions: { ...current.permissions, [key]: allowed } }));
	}
</script>

{#if editable}
	<div class="flex flex-col gap-6">
		<fieldset class="flex flex-col gap-3">
			<legend class="mb-1 font-semibold">{m.settings_permissions()}</legend>
			<p class="text-sm text-muted">{m.settings_permissions_hint()}</p>
			{#each switches as option (option.key)}
				<label class="flex items-start gap-3">
					<input
						type="checkbox"
						class="mt-1 size-5 shrink-0 accent-accent"
						bind:checked={permissions[option.key]}
						onchange={(event) => setPermission(option.key, event.currentTarget.checked)}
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

		{#if group.aiAccess != null}
			<AgentAccessSlider
				id="settings-ai-access"
				label={m.settings_ai_access()}
				hint={m.settings_ai_access_hint()}
				bind:value={aiAccess}
				onchange={(level) => change(() => ({ aiAccess: level }))}
			/>
		{/if}

		{#if error}
			<p role="alert" class="rounded-lg border border-danger/40 px-4 py-3 text-danger">{error}</p>
		{/if}
		<p class="min-h-6 text-sm text-muted" aria-live="polite">
			{saved ? m.settings_saved() : m.settings_at_once()}
		</p>
	</div>
{:else}
	<p class="rounded-lg bg-sunken px-4 py-3 text-sm">{m.settings_read_only()}</p>
	<dl class="mt-4 divide-y divide-line">
		{#each switches as option (option.key)}
			<div class="flex items-baseline justify-between gap-4 py-3">
				<dt>{option.label()}</dt>
				<dd class="shrink-0 font-semibold">
					{permissions[option.key] ? m.permission_allowed() : m.permission_not_allowed()}
				</dd>
			</div>
		{/each}
		{#if group.aiAccess != null}
			<div class="flex items-baseline justify-between gap-4 py-3">
				<dt>{m.settings_ai_access()}</dt>
				<dd class="text-end font-semibold">{accessLabel(aiAccess)}</dd>
			</div>
		{/if}
	</dl>
{/if}
