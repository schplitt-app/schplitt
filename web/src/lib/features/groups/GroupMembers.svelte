<script lang="ts">
	import { DropdownMenu } from 'bits-ui';
	import Ellipsis from '@lucide/svelte/icons/ellipsis';
	import Link from '@lucide/svelte/icons/link';
	import Pencil from '@lucide/svelte/icons/pencil';
	import ShieldCheck from '@lucide/svelte/icons/shield-check';
	import ShieldOff from '@lucide/svelte/icons/shield-off';
	import UserMinus from '@lucide/svelte/icons/user-minus';

	import { initial } from '#lib/features/people/initial.js';
	import { m } from '#lib/paraglide/messages.js';
	import { getLocale } from '#lib/paraglide/runtime.js';

	import { canRemove, type Access } from './access.js';
	import { currentMembers, type Group, type Member, type MemberRole } from './groups.js';

	let {
		group,
		access,
		onrename,
		oninvite,
		onrole,
		onremove,
		compact = false
	}: {
		group: Group;
		access: Access;
		onrename: (member: Member) => void;
		/** A personal invite for the placeholder. */
		oninvite: (member: Member) => void;
		onrole: (member: Member, role: MemberRole) => void;
		onremove: (member: Member) => void;
		/** In the column next to the page: smaller, without dividers. */
		compact?: boolean;
	} = $props();

	const locale = getLocale();
	const members = $derived(currentMembers(group, locale));

	function actionsFor(member: Member) {
		const placeholder = member.placeholder;
		return {
			rename: placeholder && access.canManageMembers,
			invite: placeholder && access.canInviteForPlaceholders,
			promote: !placeholder && access.canChangeRoles && member.role === 'member',
			demote: !placeholder && access.canChangeRoles && member.role === 'owner',
			remove: canRemove(access, group, member)
		};
	}
</script>

<ul class={compact ? 'flex flex-col' : 'divide-y divide-line border-y border-line'}>
	{#each members as member (member.id)}
		{@const actions = actionsFor(member)}
		<li
			class={[
				'flex flex-wrap items-center gap-x-3 gap-y-1',
				compact ? 'min-h-11 rounded-lg py-1 pl-3' : 'min-h-14 py-2'
			]}
		>
			<span
				aria-hidden="true"
				class={[
					'grid shrink-0 place-items-center rounded-full font-bold',
					compact ? 'size-7 text-sm' : 'size-9',
					member.placeholder
						? 'border border-dashed border-muted text-muted'
						: 'bg-accent-soft text-accent'
				]}>{initial(member.displayName, locale)}</span
			>
			<span class={['min-w-0 flex-1 truncate', !compact && 'text-lg']}>{member.displayName}</span>
			<span class={['flex gap-1.5', compact ? 'text-xs' : 'text-sm']}>
				{#if member.id === group.me}
					<span class="rounded-full bg-sunken px-2.5 py-0.5">{m.member_you()}</span>
				{/if}
				{#if member.role === 'owner'}
					<span class="rounded-full bg-accent-soft px-2.5 py-0.5 text-accent"
						>{m.member_owner()}</span
					>
				{/if}
				{#if member.placeholder}
					<span class="rounded-full border border-line px-2.5 py-0.5 text-muted"
						>{m.member_placeholder()}</span
					>
				{/if}
			</span>
			{#if Object.values(actions).some(Boolean)}
				<DropdownMenu.Root>
					<DropdownMenu.Trigger
						class={['btn-quiet px-0', compact ? 'size-9' : 'size-11']}
						aria-label={m.member_actions({ name: member.displayName })}
					>
						<Ellipsis class="size-5" aria-hidden="true" />
					</DropdownMenu.Trigger>
					<DropdownMenu.Portal>
						<DropdownMenu.Content class="menu-panel" align="end" sideOffset={6}>
							{#if actions.rename}
								<DropdownMenu.Item class="menu-item" onSelect={() => onrename(member)}>
									<Pencil class="size-4" aria-hidden="true" />
									{m.member_rename()}
								</DropdownMenu.Item>
							{/if}
							{#if actions.invite}
								<DropdownMenu.Item class="menu-item" onSelect={() => oninvite(member)}>
									<Link class="size-4" aria-hidden="true" />
									{m.member_invite_personal()}
								</DropdownMenu.Item>
							{/if}
							{#if actions.promote}
								<DropdownMenu.Item class="menu-item" onSelect={() => onrole(member, 'owner')}>
									<ShieldCheck class="size-4" aria-hidden="true" />
									{m.member_make_owner()}
								</DropdownMenu.Item>
							{/if}
							{#if actions.demote}
								<DropdownMenu.Item class="menu-item" onSelect={() => onrole(member, 'member')}>
									<ShieldOff class="size-4" aria-hidden="true" />
									{member.id === group.me ? m.member_step_down() : m.member_make_member()}
								</DropdownMenu.Item>
							{/if}
							{#if actions.remove}
								<DropdownMenu.Item class="menu-item text-danger" onSelect={() => onremove(member)}>
									<UserMinus class="size-4" aria-hidden="true" />
									{m.member_remove()}
								</DropdownMenu.Item>
							{/if}
						</DropdownMenu.Content>
					</DropdownMenu.Portal>
				</DropdownMenu.Root>
			{/if}
		</li>
	{/each}
</ul>
