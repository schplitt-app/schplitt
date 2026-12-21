<script lang="ts">
	import { DropdownMenu } from 'bits-ui';
	import Ellipsis from '@lucide/svelte/icons/ellipsis';
	import Pencil from '@lucide/svelte/icons/pencil';
	import Trash from '@lucide/svelte/icons/trash-2';

	import { canChangeCategory, type Access } from '#lib/features/groups/access.js';
	import type { Group } from '#lib/features/groups/groups.js';
	import { m } from '#lib/paraglide/messages.js';
	import { getLocale } from '#lib/paraglide/runtime.js';

	import { categoryName, sortedCategories, type Category } from './categories.js';
	import CategoryIcon from './CategoryIcon.svelte';

	let {
		group,
		access,
		categories,
		onrename,
		ondelete
	}: {
		group: Group;
		access: Access;
		/** The group's categories, without deleted ones. */
		categories: Category[];
		onrename: (category: Category) => void;
		ondelete: (category: Category) => void;
	} = $props();

	const listed = $derived(sortedCategories(categories, getLocale()));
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
			{@const changeable = canChangeCategory(access, group, category)}
			<li class="flex min-h-14 items-center gap-3 py-2">
				{@render label(category)}
				{#if changeable}
					<DropdownMenu.Root>
						<DropdownMenu.Trigger
							class="btn-quiet size-11 px-0"
							aria-label={m.category_actions({ name: categoryName(category) })}
						>
							<Ellipsis class="size-5" aria-hidden="true" />
						</DropdownMenu.Trigger>
						<DropdownMenu.Portal>
							<DropdownMenu.Content class="menu-panel" align="end" sideOffset={6}>
								<DropdownMenu.Item class="menu-item" onSelect={() => onrename(category)}>
									<Pencil class="size-4" aria-hidden="true" />
									{m.category_rename()}
								</DropdownMenu.Item>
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
