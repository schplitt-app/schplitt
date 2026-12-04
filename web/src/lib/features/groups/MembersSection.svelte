<script lang="ts">
	import { invalidate } from '$app/navigation';
	import { page } from '$app/state';
	import Link from '@lucide/svelte/icons/link';
	import UserPlus from '@lucide/svelte/icons/user-plus';

	import { errorMessage } from '#lib/api/error-message.js';
	import { accessOf } from './access.js';
	import GroupMembers from './GroupMembers.svelte';
	import {
		currentMembers,
		removeMember,
		updateMember,
		type Member,
		type MemberRole
	} from './groups.js';
	import PlaceholderForm from './PlaceholderForm.svelte';
	import InviteForm from '#lib/features/invites/InviteForm.svelte';
	import InviteList from '#lib/features/invites/InviteList.svelte';
	import { revokeInvite, type Invite } from '#lib/features/invites/invites.js';
	import ConfirmDialog from '#lib/features/shell/ConfirmDialog.svelte';
	import FormDialog from '#lib/features/shell/FormDialog.svelte';
	import { m } from '#lib/paraglide/messages.js';
	import { getLocale } from '#lib/paraglide/runtime.js';

	import type { Group } from './groups.js';

	let {
		group,
		invites,
		compact = false
	}: {
		group: Group;
		/** The open invites, if the user may invite. */
		invites: Invite[];
		/** In the column next to the page: smaller, open invites folded. */
		compact?: boolean;
	} = $props();

	const access = $derived(accessOf(group));
	const id = $props.id();

	/** What the form dialog shows. */
	let dialog:
		| { kind: 'placeholder'; member: Member | null }
		| { kind: 'invite'; placeholder: Member | null } = $state({
		kind: 'placeholder',
		member: null
	});
	let dialogOpen = $state(false);
	let removing: Member | null = $state(null);
	let confirmOpen = $state(false);
	let actionError: string | null = $state(null);

	function openDialog(next: typeof dialog) {
		actionError = null;
		dialog = next;
		dialogOpen = true;
	}

	async function placeholderSaved() {
		dialogOpen = false;
		await invalidate('app:group');
	}

	async function changeRole(member: Member, role: MemberRole) {
		actionError = null;
		try {
			await updateMember(group.id, member, { role });
			await invalidate('app:group');
		} catch (cause) {
			actionError = errorMessage(cause);
		}
	}

	function askRemove(member: Member) {
		actionError = null;
		removing = member;
		confirmOpen = true;
	}

	async function remove() {
		if (!removing) return;
		await removeMember(group.id, removing);
		await invalidate('app:group');
	}

	async function revoke(invite: Invite) {
		actionError = null;
		try {
			await revokeInvite(group.id, invite.id);
			await invalidate('app:invites');
		} catch (cause) {
			actionError = errorMessage(cause);
		}
	}
</script>

{#snippet actions()}
	<div class={['flex flex-wrap gap-2', compact && 'px-1']}>
		{#if access.canManageMembers}
			<button
				type="button"
				class="btn-quiet border border-line"
				onclick={() => openDialog({ kind: 'placeholder', member: null })}
			>
				<UserPlus class="size-5" aria-hidden="true" />
				{m.placeholder_add()}
			</button>
		{/if}
		{#if access.canInvite}
			<button
				type="button"
				class="btn-primary"
				onclick={() => openDialog({ kind: 'invite', placeholder: null })}
			>
				<Link class="size-5" aria-hidden="true" />
				{m.invite_create()}
			</button>
		{/if}
	</div>
{/snippet}

{#if access}
	<section aria-labelledby="{id}-members-title">
		<div class="flex flex-wrap items-center justify-between gap-3">
			<h2
				id="{id}-members-title"
				class={compact ? 'px-3 text-sm font-semibold text-muted' : 'text-xl font-bold'}
			>
				{m.members_title()}
				<span class="font-normal text-muted tabular-nums"
					>{currentMembers(group, getLocale()).length}</span
				>
			</h2>
			{#if !compact}
				{@render actions()}
			{/if}
		</div>

		{#if actionError}
			<p role="alert" class="mt-4 rounded-lg border border-danger/40 px-4 py-3 text-danger">
				{actionError}
			</p>
		{/if}

		<div class={compact ? 'mt-2' : 'mt-4'}>
			<GroupMembers
				{group}
				{access}
				{compact}
				onrename={(member) => openDialog({ kind: 'placeholder', member })}
				oninvite={(member) => openDialog({ kind: 'invite', placeholder: member })}
				onrole={changeRole}
				onremove={askRemove}
			/>
		</div>
		{#if compact}
			<div class="mt-3">
				{@render actions()}
			</div>
		{:else}
			<p class="mt-3 max-w-prose text-sm text-muted">{m.members_placeholder_hint()}</p>
		{/if}
	</section>

	{#if access.canInvite && compact}
		{#if invites.length > 0}
			<details class="mt-4 px-1">
				<summary class="cursor-pointer px-2 text-sm font-semibold text-muted">
					{m.invites_title()} <span class="tabular-nums">{invites.length}</span>
				</summary>
				<div class="mt-2">
					<InviteList {group} {access} {invites} onrevoke={revoke} />
				</div>
			</details>
		{/if}
	{:else if access.canInvite}
		<section class="mt-10" aria-labelledby="{id}-invites-title">
			<h2 id="{id}-invites-title" class="text-xl font-bold">{m.invites_title()}</h2>
			{#if invites.length === 0}
				<p class="mt-3 max-w-prose text-muted">{m.invites_none()}</p>
			{:else}
				<div class="mt-3">
					<InviteList {group} {access} {invites} onrevoke={revoke} />
				</div>
			{/if}
		</section>
	{/if}

	<FormDialog
		bind:open={dialogOpen}
		title={dialog.kind === 'invite'
			? dialog.placeholder
				? m.invite_personal_title({ name: dialog.placeholder.displayName })
				: m.invite_title()
			: dialog.member
				? m.placeholder_rename_title()
				: m.placeholder_add_title()}
		description={dialog.kind === 'invite'
			? dialog.placeholder
				? m.invite_personal_description({ name: dialog.placeholder.displayName })
				: m.invite_description()
			: dialog.member
				? undefined
				: m.placeholder_add_description()}
	>
		{#if dialog.kind === 'invite'}
			<InviteForm
				{group}
				placeholder={dialog.placeholder}
				origin={page.url.origin}
				oncreated={() => invalidate('app:invites')}
			/>
		{:else}
			<PlaceholderForm groupId={group.id} member={dialog.member} ondone={placeholderSaved} />
		{/if}
	</FormDialog>

	<ConfirmDialog
		bind:open={confirmOpen}
		title={m.member_remove_title({ name: removing?.displayName ?? '' })}
		question={m.member_remove_question({ name: removing?.displayName ?? '' })}
		confirmLabel={m.member_remove()}
		onconfirm={remove}
	/>
{/if}
