<script lang="ts">
	import { DropdownMenu } from 'bits-ui';
	import Ellipsis from '@lucide/svelte/icons/ellipsis';
	import Pencil from '@lucide/svelte/icons/pencil';
	import RotateCcw from '@lucide/svelte/icons/rotate-ccw';
	import Trash from '@lucide/svelte/icons/trash-2';

	import { errorMessage } from '#lib/api/error-message.js';
	import {
		canChangeBuiltInCategories,
		canChangeCategory,
		type Access
	} from '#lib/features/groups/access.js';
	import type { Group } from '#lib/features/groups/groups.js';
	import { m } from '#lib/paraglide/messages.js';
	import { getLocale } from '#lib/paraglide/runtime.js';

	import { categoryName, deletedBuiltIns, ownCategories, type Category } from './categories.js';
	import CategoryIcon from './CategoryIcon.svelte';

	let {
		group,
		access,
		categories,
		onrename,
		ondelete,
		onrestore
	}: {
		group: Group;
		access: Access;
		/** All of the group's categories, without deleted ones. */
		categories: Category[];
		onrename: (category: Category) => void;
		ondelete: (category: Category) => void;
		/** Restores a built-in category; a thrown error is shown. */
		onrestore: (category: Category) => Promise<void>;
	} = $props();

	const listed = $derived([
		...categories.filter((category) => category.key != null),
		...ownCategories(categories, getLocale())
	]);
	const changesBuiltIns = $derived(canChangeBuiltInCategories(access, group));
	const deleted = $derived(
		group.builtInCategoriesDeletable === true ? deletedBuiltIns(categories) : []
	);

	let restoring = $state(false);
	let error: string | null = $state(null);

	async function restore(category: Category) {
		restoring = true;
		error = null;
		try {
			await onrestore(category);
		} catch (cause) {
			error = errorMessage(cause);
		} finally {
			restoring = false;
		}
	}
</script>

{#snippet label(category: Category)}
	<span
		aria-hidden="true"
		class="grid size-9 shrink-0 place-items-center rounded-full bg-accent-soft text-accent"
	>
		<CategoryIcon {category} />
	</span>
	<span class="min-w-0 flex-1 truncate text-lg">{categoryName(category)}</span>
{/snippet}

{#if listed.length === 0}
	<p class="max-w-prose text-muted">{m.categories_none()}</p>
{:else}
	<ul class="divide-y divide-line border-y border-line">
		{#each listed as category (category.id)}
			{@const renamable = canChangeCategory(access, group, category)}
			<li class="flex min-h-14 items-center gap-3 py-2">
				{@render label(category)}
				{#if renamable || (category.key != null && changesBuiltIns)}
					<DropdownMenu.Root>
						<DropdownMenu.Trigger
							class="btn-quiet size-11 px-0"
							aria-label={m.category_actions({ name: categoryName(category) })}
						>
							<Ellipsis class="size-5" aria-hidden="true" />
						</DropdownMenu.Trigger>
						<DropdownMenu.Portal>
							<DropdownMenu.Content class="menu-panel" align="end" sideOffset={6}>
								{#if renamable}
									<DropdownMenu.Item class="menu-item" onSelect={() => onrename(category)}>
										<Pencil class="size-4" aria-hidden="true" />
										{m.category_rename()}
									</DropdownMenu.Item>
								{/if}
								<DropdownMenu.Item
									class="menu-item text-danger"
									onSelect={() => ondelete(category)}
								>
									<Trash class="size-4" aria-hidden="true" />
									{m.category_delete()}
								</DropdownMenu.Item>
							</DropdownMenu.Content>
						</DropdownMenu.Portal>
					</DropdownMenu.Root>
				{/if}
			</li>
		{/each}
	</ul>
{/if}

{#if deleted.length > 0}
	<h3 id="categories-deleted" class="mt-8 mb-2 font-semibold">{m.categories_deleted_title()}</h3>
	<ul class="divide-y divide-line border-y border-line" aria-labelledby="categories-deleted">
		{#each deleted as category (category.id)}
			<li class="flex min-h-14 items-center gap-3 py-2">
				{@render label(category)}
				{#if changesBuiltIns}
					<button
						type="button"
						class="btn-quiet shrink-0"
						aria-label={m.category_restore_name({ name: categoryName(category) })}
						disabled={restoring}
						onclick={() => restore(category)}
					>
						<RotateCcw class="size-5 max-sm:hidden" aria-hidden="true" />
						{m.category_restore()}
					</button>
				{/if}
			</li>
		{/each}
	</ul>
{/if}
{#if error}
	<p role="alert" class="mt-4 rounded-lg border border-danger/40 px-4 py-3 text-danger">{error}</p>
{/if}
