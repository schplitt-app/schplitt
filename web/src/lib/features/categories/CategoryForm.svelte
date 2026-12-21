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
	import { CATEGORY_ICONS, iconKey, type CategoryIconKey } from './category-icons.js';

	let {
		groupId,
		withIcons,
		categories,
		category,
		ondone
	}: {
		groupId: string;
		/** Whether the server takes icons (ADR 0005). */
		withIcons: boolean;
		/** The group's categories, to catch a name that is taken before asking the server. */
		categories: Category[];
		/** The category to rename; a new one without. */
		category: Category | null;
		ondone: () => void;
	} = $props();

	// The dialog creates the form anew each time it opens.
	const initial = untrack(() => category);
	let name = $state(initial?.name ?? '');
	/** What the user picked; until then the stored icon shows, and stays even if this version does not know it. */
	let picked: CategoryIconKey | null = $state(null);
	const shownIcon = $derived(picked ?? iconKey(initial?.icon));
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
			const chosen = withIcons ? picked : null;
			if (initial) {
				const changed =
					name.trim() !== initial.name || (chosen != null && chosen !== (initial.icon ?? 'tag'));
				if (changed) await renameCategory(groupId, initial, name, chosen);
			} else {
				await addCategory(groupId, name, chosen);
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

	{#if withIcons}
		<fieldset class="flex flex-col gap-1.5">
			<legend class="mb-1.5 font-semibold">{m.category_icon()}</legend>
			<div class="flex flex-wrap gap-1">
				{#each Object.entries(CATEGORY_ICONS) as [key, choice] (key)}
					{@const Icon = choice.icon}
					<label
						class="relative grid size-11 cursor-pointer place-items-center rounded-full text-muted has-checked:bg-accent-soft has-checked:text-accent has-focus-visible:ring-2 has-focus-visible:ring-accent hover:bg-sunken"
						title={choice.label()}
					>
						<!-- Invisible, over the icon, so it takes taps and focus there. -->
						<input
							type="radio"
							name="category-icon"
							class="absolute inset-0 cursor-pointer opacity-0"
							value={key}
							checked={key === shownIcon}
							onchange={() => (picked = key as CategoryIconKey)}
							aria-label={choice.label()}
						/>
						<Icon class="size-5" aria-hidden="true" />
					</label>
				{/each}
			</div>
		</fieldset>
	{/if}

	{#if error}
		<p role="alert" class="rounded-lg border border-danger/40 px-4 py-3 text-danger">{error}</p>
	{/if}

	<button type="submit" class="btn-primary sm:self-end" disabled={saving}>
		{initial ? m.save() : m.category_add_submit()}
	</button>
</form>
