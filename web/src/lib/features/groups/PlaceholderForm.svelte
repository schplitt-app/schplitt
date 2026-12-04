<script lang="ts">
	import { untrack } from 'svelte';

	import { errorMessage } from '#lib/api/error-message.js';
	import { m } from '#lib/paraglide/messages.js';

	import { addPlaceholder, isValidMemberName, updateMember, type Member } from './groups.js';

	let {
		groupId,
		member,
		ondone
	}: {
		groupId: string;
		/** The placeholder to rename; a new one without. */
		member: Member | null;
		ondone: () => void;
	} = $props();

	// The dialog creates the form anew each time it opens.
	const initial = untrack(() => member);
	let name = $state(initial?.displayName ?? '');
	let touched = $state(false);
	let saving = $state(false);
	let error: string | null = $state(null);

	const invalid = $derived(touched && !isValidMemberName(name));

	async function submit(event: SubmitEvent) {
		event.preventDefault();
		touched = true;
		if (!isValidMemberName(name) || saving) return;
		saving = true;
		error = null;
		try {
			if (initial) {
				await updateMember(groupId, initial, { displayName: name });
			} else {
				await addPlaceholder(groupId, name);
			}
			ondone();
		} catch (cause) {
			error = errorMessage(cause);
		} finally {
			saving = false;
		}
	}
</script>

<form class="mt-6 flex flex-col gap-5" onsubmit={submit} novalidate>
	<div class="flex flex-col gap-1.5">
		<label for="placeholder-name" class="font-semibold">{m.group_name()}</label>
		<input
			id="placeholder-name"
			class="field"
			bind:value={name}
			onblur={() => (touched = true)}
			autocomplete="off"
			required
			aria-invalid={invalid}
			aria-describedby={invalid ? 'placeholder-name-error' : undefined}
		/>
		{#if invalid}
			<p id="placeholder-name-error" class="text-sm text-danger">{m.group_name_invalid()}</p>
		{/if}
	</div>

	{#if error}
		<p role="alert" class="rounded-lg border border-danger/40 px-4 py-3 text-danger">{error}</p>
	{/if}

	<button type="submit" class="btn-primary sm:self-end" disabled={saving}>
		{initial ? m.save() : m.placeholder_add_submit()}
	</button>
</form>
