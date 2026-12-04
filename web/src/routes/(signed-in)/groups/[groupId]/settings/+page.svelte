<script lang="ts">
	import { goto, invalidate } from '$app/navigation';
	import { resolve } from '$app/paths';
	import LogOut from '@lucide/svelte/icons/log-out';
	import Plus from '@lucide/svelte/icons/plus';
	import Trash from '@lucide/svelte/icons/trash-2';

	import { deleteCategory, type Category } from '#lib/features/categories/categories.js';
	import CategoryForm from '#lib/features/categories/CategoryForm.svelte';
	import GroupCategories from '#lib/features/categories/GroupCategories.svelte';
	import GroupExport from '#lib/features/export/GroupExport.svelte';

	import { accessOf } from '#lib/features/groups/access.js';
	import GroupSettingsForm from '#lib/features/groups/GroupSettingsForm.svelte';
	import { deleteGroup, removeMember } from '#lib/features/groups/groups.js';
	import ConfirmDialog from '#lib/features/shell/ConfirmDialog.svelte';
	import FormDialog from '#lib/features/shell/FormDialog.svelte';
	import { m } from '#lib/paraglide/messages.js';

	import type { PageProps } from './$types';

	let { data }: PageProps = $props();

	const access = $derived(data.group ? accessOf(data.group) : null);
	let leaveOpen = $state(false);
	let deleteOpen = $state(false);
	/** The category the form renames; a new one without. */
	let editing: Category | null = $state(null);
	let categoryFormOpen = $state(false);
	let deleting: Category | null = $state(null);
	let categoryDeleteOpen = $state(false);

	function openCategoryForm(category: Category | null) {
		editing = category;
		categoryFormOpen = true;
	}

	async function categorySaved() {
		categoryFormOpen = false;
		// The group's layout loads the categories.
		await invalidate('app:group');
	}

	async function removeCategory() {
		if (!data.group || !deleting) return;
		await deleteCategory(data.group.id, deleting);
		// The group's layout loads the categories.
		await invalidate('app:group');
	}

	async function leave() {
		const group = data.group;
		const me = group?.members.find((member) => member.id === group.me);
		if (!group || !me) return;
		await removeMember(group.id, me);
		await invalidate('app:groups');
		await goto(resolve('/(signed-in)'));
	}

	async function remove() {
		if (!data.group) return;
		await deleteGroup(data.group);
		await invalidate('app:groups');
		await goto(resolve('/(signed-in)'));
	}
</script>

<svelte:head>
	{#if data.group}
		<title>{m.nav_settings()} – {data.group.name} – {m.app_name()}</title>
	{/if}
</svelte:head>

{#if data.group && access}
	{@const group = data.group}

	<section class="mt-8" aria-labelledby="settings-title">
		<h2 id="settings-title" class="text-xl font-bold">{m.settings_title()}</h2>
		<div class="mt-4">
			{#key `${group.id}-${access.canChangeSettings}`}
				<GroupSettingsForm
					{group}
					currencies={data.currencies}
					editable={access.canChangeSettings}
					onsaved={() => invalidate('app:group')}
				/>
			{/key}
		</div>
	</section>

	<section class="mt-12 border-t border-line pt-8" aria-labelledby="categories-title">
		<div class="flex flex-wrap items-center justify-between gap-3">
			<h2 id="categories-title" class="text-xl font-bold">{m.categories_title()}</h2>
			<button
				type="button"
				class="btn-quiet border border-line"
				onclick={() => openCategoryForm(null)}
			>
				<Plus class="size-5" aria-hidden="true" />
				{m.category_add()}
			</button>
		</div>
		<p class="mt-1 max-w-prose text-muted">{m.categories_hint()}</p>
		<div class="mt-4">
			<GroupCategories
				{group}
				{access}
				categories={data.categories}
				onrename={openCategoryForm}
				ondelete={(category) => {
					deleting = category;
					categoryDeleteOpen = true;
				}}
			/>
		</div>
		<p class="mt-3 max-w-prose text-sm text-muted">{m.categories_rights_hint()}</p>
	</section>

	<section class="mt-12 border-t border-line pt-8" aria-labelledby="export-title">
		<h2 id="export-title" class="text-xl font-bold">{m.export_title()}</h2>
		<p class="mt-1 max-w-prose text-muted">{m.export_hint()}</p>
		<div class="mt-4">
			<GroupExport {group} categories={data.categories} currencies={data.currencies} />
		</div>
	</section>

	<section class="mt-12 border-t border-line pt-8" aria-labelledby="leave-title">
		<h2 id="leave-title" class="text-xl font-bold">{m.leave_title()}</h2>
		<p class="mt-1 max-w-prose text-muted">{m.leave_hint()}</p>
		<button
			type="button"
			class="btn-quiet mt-4 border border-line text-danger"
			onclick={() => (leaveOpen = true)}
		>
			<LogOut class="size-5" aria-hidden="true" />
			{m.leave_submit()}
		</button>
	</section>

	{#if access.canChangeSettings}
		<section class="mt-10" aria-labelledby="delete-title">
			<h2 id="delete-title" class="text-xl font-bold">{m.group_delete_title()}</h2>
			<p class="mt-1 max-w-prose text-muted">{m.group_delete_hint()}</p>
			<button
				type="button"
				class="btn-quiet mt-4 border border-line text-danger"
				onclick={() => (deleteOpen = true)}
			>
				<Trash class="size-5" aria-hidden="true" />
				{m.group_delete_submit()}
			</button>
		</section>
	{/if}

	<FormDialog
		bind:open={categoryFormOpen}
		title={editing ? m.category_rename_title() : m.category_add_title()}
	>
		<CategoryForm
			groupId={group.id}
			categories={data.categories}
			category={editing}
			ondone={categorySaved}
		/>
	</FormDialog>
	<ConfirmDialog
		bind:open={categoryDeleteOpen}
		title={m.category_delete_title({ name: deleting?.name ?? '' })}
		question={m.category_delete_question()}
		confirmLabel={m.category_delete()}
		onconfirm={removeCategory}
	/>
	<ConfirmDialog
		bind:open={leaveOpen}
		title={m.leave_confirm_title({ group: group.name })}
		question={m.leave_confirm_question()}
		confirmLabel={m.leave_submit()}
		onconfirm={leave}
	/>
	<ConfirmDialog
		bind:open={deleteOpen}
		title={m.group_delete_confirm_title({ group: group.name })}
		question={m.group_delete_confirm_question()}
		confirmLabel={m.group_delete_submit()}
		onconfirm={remove}
	/>
{/if}
