<script lang="ts">
	import { goto, invalidate } from '$app/navigation';
	import { resolve } from '$app/paths';
	import { page } from '$app/state';

	import { m } from '#lib/paraglide/messages.js';

	import type { Invite } from '#lib/features/invites/invites.js';

	import CreateGroupDialog from './CreateGroupDialog.svelte';
	import GroupBalance from './GroupBalance.svelte';
	import type { Group, GroupSummary } from './groups.js';
	import MembersSection from './MembersSection.svelte';

	let {
		groups,
		defaultCurrency,
		group = null,
		invites = []
	}: {
		groups: GroupSummary[];
		defaultCurrency: string;
		/** The group open on the page, whose members show below the groups. */
		group?: Group | null;
		invites?: Invite[];
	} = $props();

	async function created(group: Group) {
		await invalidate('app:groups');
		await goto(resolve('/(signed-in)/groups/[groupId]', { groupId: group.id }));
	}
</script>

<!-- The groups next to every page on wide screens, and the open group's
members below them. -->
<nav aria-labelledby="sidebar-groups-title" class="flex flex-col gap-4">
	<h2 id="sidebar-groups-title" class="px-3 text-sm font-semibold text-muted">
		{m.groups_title()}
	</h2>
	{#if groups.length > 0}
		<ul class="flex flex-col gap-0.5">
			{#each groups as group (group.id)}
				{@const current = page.params.groupId === group.id}
				<li>
					<a
						href={resolve('/(signed-in)/groups/[groupId]', { groupId: group.id })}
						aria-current={current ? 'page' : undefined}
						class={[
							'flex min-h-11 items-center gap-3 rounded-lg px-3 py-2',
							current ? 'bg-accent-soft font-semibold text-accent' : 'hover:bg-sunken'
						]}
					>
						<span class="flex min-w-0 flex-1 flex-col">
							<span class="truncate">{group.name}</span>
							<span class="font-normal"
								><GroupBalance balance={group.balance ?? 0} currency={group.baseCurrency} /></span
							>
						</span>
					</a>
				</li>
			{/each}
		</ul>
	{/if}
	<div class="px-1">
		<CreateGroupDialog {defaultCurrency} oncreated={created} />
	</div>
</nav>

{#if group}
	<div class="mt-8 border-t border-line pt-6">
		{#key group.id}
			<MembersSection {group} {invites} compact />
		{/key}
	</div>
{/if}
