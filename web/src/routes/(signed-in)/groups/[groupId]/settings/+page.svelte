<script lang="ts">
	import { goto, invalidate } from '$app/navigation';
	import { resolve } from '$app/paths';
	import Download from '@lucide/svelte/icons/download';
	import LogOut from '@lucide/svelte/icons/log-out';
	import Plus from '@lucide/svelte/icons/plus';
	import Settings from '@lucide/svelte/icons/settings';
	import ShieldCheck from '@lucide/svelte/icons/shield-check';
	import Tag from '@lucide/svelte/icons/tag';
	import Trash from '@lucide/svelte/icons/trash-2';

	import {
		categoryName,
		deleteCategory,
		ownCategories,
		restoreCategory,
		type Category
	} from '#lib/features/categories/categories.js';
	import CategoryForm from '#lib/features/categories/CategoryForm.svelte';
	import GroupCategories from '#lib/features/categories/GroupCategories.svelte';
	import { currencyLabel } from '#lib/features/currencies/currencies.js';
	import GroupExport from '#lib/features/export/GroupExport.svelte';
	import { accessOf } from '#lib/features/groups/access.js';
	import GroupGeneralForm from '#lib/features/groups/GroupGeneralForm.svelte';
	import GroupPermissions from '#lib/features/groups/GroupPermissions.svelte';
	import { deleteGroup, removeMember } from '#lib/features/groups/groups.js';
	import { OpenTopic } from '#lib/features/settings/open-topic.svelte.js';
	import SettingsCard from '#lib/features/settings/SettingsCard.svelte';
	import SettingsLayout from '#lib/features/settings/SettingsLayout.svelte';
	import ConfirmDialog from '#lib/features/shell/ConfirmDialog.svelte';
	import FormDialog from '#lib/features/shell/FormDialog.svelte';
	import { m } from '#lib/paraglide/messages.js';
	import { getLocale } from '#lib/paraglide/runtime.js';

	import type { PageProps } from './$types';

	let { data }: PageProps = $props();

	const access = $derived(data.group ? accessOf(data.group) : null);
	const open = new OpenTopic();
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

	async function bringBack(category: Category) {
		if (!data.group) return;
		await restoreCategory(data.group.id, category);
		await invalidate('app:group');
	}

	async function generalSaved() {
		await invalidate('app:group');
		open.saved();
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

	{#snippet general()}
		{#if access.canChangeSettings}
			<GroupGeneralForm
				{group}
				currencies={data.currencies}
				onsaved={generalSaved}
				oncancel={() => open.close()}
			/>
		{:else}
			<p class="rounded-lg bg-sunken px-4 py-3 text-sm">{m.settings_read_only()}</p>
			<dl class="mt-4 divide-y divide-line">
				<div class="py-3">
					<dt class="text-sm text-muted">{m.group_name()}</dt>
					<dd class="break-words">{group.name}</dd>
				</div>
				<div class="py-3">
					<dt class="text-sm text-muted">{m.group_base_currency()}</dt>
					<dd>{currencyLabel(group.baseCurrency, getLocale())}</dd>
				</div>
			</dl>
		{/if}
	{/snippet}

	{#snippet categories()}
		<GroupCategories
			{group}
			{access}
			categories={data.categories}
			onrename={openCategoryForm}
			ondelete={(category) => {
				deleting = category;
				categoryDeleteOpen = true;
			}}
			onrestore={bringBack}
		/>
		<button
			type="button"
			class="btn-quiet mt-4 border border-line"
			onclick={() => openCategoryForm(null)}
		>
			<Plus class="size-5" aria-hidden="true" />
			{m.category_add()}
		</button>
		<p class="mt-4 text-sm text-muted">{m.categories_rights_hint()}</p>
	{/snippet}

	{#snippet permissions()}
		<GroupPermissions
			{group}
			editable={access.canChangeSettings}
			onchanged={() => invalidate('app:group')}
		/>
	{/snippet}

	{#snippet exporting()}
		<GroupExport {group} categories={data.categories} currencies={data.currencies} />
	{/snippet}

	{#snippet actions()}
		<li>
			<SettingsCard
				icon={LogOut}
				title={m.leave_submit()}
				summary={m.leave_hint()}
				danger
				onclick={() => (leaveOpen = true)}
			/>
		</li>
		{#if access.canChangeSettings}
			<li>
				<SettingsCard
					icon={Trash}
					title={m.group_delete_submit()}
					summary={m.group_delete_hint()}
					danger
					onclick={() => (deleteOpen = true)}
				/>
			</li>
		{/if}
	{/snippet}

	<SettingsLayout
		{open}
		topics={[
			{
				id: 'general',
				icon: Settings,
				title: m.settings_general(),
				summary: `${group.name} · ${group.baseCurrency}`,
				content: general
			},
			{
				id: 'categories',
				icon: Tag,
				title: m.categories_title(),
				summary: m.categories_summary({
					count: ownCategories(data.categories, getLocale()).length
				}),
				description: m.categories_hint(),
				content: categories
			},
			{
				id: 'permissions',
				icon: ShieldCheck,
				title: m.settings_rights(),
				summary: m.settings_rights_summary(),
				content: permissions
			},
			{
				id: 'export',
				icon: Download,
				title: m.export_title(),
				summary: m.export_summary(),
				description: m.export_hint(),
				content: exporting
			}
		]}
		{actions}
	/>

	<FormDialog
		bind:open={categoryFormOpen}
		title={editing ? m.category_rename_title() : m.category_add_title()}
	>
		<CategoryForm
			groupId={group.id}
			withIcons={group.builtInCategoriesDeletable === true}
			categories={data.categories}
			category={editing}
			ondone={categorySaved}
		/>
	</FormDialog>
	<ConfirmDialog
		bind:open={categoryDeleteOpen}
		title={m.category_delete_title({ name: deleting ? categoryName(deleting) : '' })}
		question={deleting?.key != null
			? m.category_delete_built_in_question()
			: m.category_delete_question()}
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
