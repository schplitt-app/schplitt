<script lang="ts">
	import { untrack } from 'svelte';

	import { errorMessage } from '#lib/api/error-message.js';
	import { m } from '#lib/paraglide/messages.js';

	import {
		addCategory,
		CATEGORY_NAME_MAX,
		isCategoryNameTaken,
		isValidCategoryName,
		renameCategory,
		type Category
	} from './categories.js';

	let {
		groupId,
		categories,
		category,
		ondone
	}: {
		groupId: string;
		/** The group's categories, to catch a name that is taken before asking the server. */
		categories: Category[];
		/** The category to rename; a new one without. */
		category: Category | null;
		ondone: () => void;
	} = $props();

	// The dialog creates the form anew each time it opens.
	const initial = untrack(() => category);
	let name = $state(initial?.name ?? '');
	let touched = $state(false);
	let saving = $state(false);
	let error: string | null = $state(null);

	const problem = $derived.by(() => {
		if (!isValidCategoryName(name)) return m.category_name_invalid();
		if (isCategoryNameTaken(categories, name, initial?.id)) return m.category_name_taken();
		return null;
	});
	const shown = $derived(touched ? problem : null);

	async function submit(event: SubmitEvent) {
		event.preventDefault();
		touched = true;
		if (problem || saving) return;
		saving = true;
		error = null;
		try {
			if (initial) {
				if (name.trim() !== initial.name) await renameCategory(groupId, initial, name);
			} else {
				await addCategory(groupId, name);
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
		<label for="category-name" class="font-semibold">{m.group_name()}</label>
		<input
			id="category-name"
			class="field"
			bind:value={name}
			onblur={() => (touched = true)}
			maxlength={CATEGORY_NAME_MAX}
			autocomplete="off"
			required
			aria-invalid={shown != null}
			aria-describedby={shown ? 'category-name-error' : undefined}
		/>
		{#if shown}
			<p id="category-name-error" class="text-sm text-danger">{shown}</p>
		{/if}
	</div>

	{#if error}
		<p role="alert" class="rounded-lg border border-danger/40 px-4 py-3 text-danger">{error}</p>
	{/if}

	<button type="submit" class="btn-primary sm:self-end" disabled={saving}>
		{initial ? m.save() : m.category_add_submit()}
	</button>
</form>
