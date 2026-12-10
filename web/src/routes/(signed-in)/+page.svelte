<script lang="ts">
	import { goto } from '$app/navigation';
	import { resolve } from '$app/paths';
	import ChevronRight from '@lucide/svelte/icons/chevron-right';

	import CreateGroupDialog from '#lib/features/groups/CreateGroupDialog.svelte';
	import GroupBalance from '#lib/features/groups/GroupBalance.svelte';
	import type { Group } from '#lib/features/groups/groups.js';
	import { m } from '#lib/paraglide/messages.js';

	import type { PageProps } from './$types';

	let { data }: PageProps = $props();

	function openGroup(group: Group) {
		goto(resolve('/(signed-in)/groups/[groupId]', { groupId: group.id }));
	}
</script>

<svelte:head>
	<title>{m.groups_title()} – {m.app_name()}</title>
</svelte:head>

<!-- From 1024 px the groups are on the left already. -->
<div class="flex flex-wrap items-center justify-between gap-4 lg:hidden">
	<h1 class="text-3xl font-bold tracking-tight">{m.groups_title()}</h1>
	{#if data.user}
		<CreateGroupDialog defaultCurrency={data.user.defaultCurrency} oncreated={openGroup} />
	{/if}
</div>

{#if data.groups.length === 0}
	<p class="mt-10 max-w-prose text-lg text-muted lg:mt-0">{m.groups_empty()}</p>
{:else}
	<p class="hidden max-w-prose text-lg text-muted lg:block">{m.groups_pick()}</p>
	<ul class="mt-8 divide-y divide-line border-y border-line lg:hidden">
		{#each data.groups as group (group.id)}
			<li>
				<a
					href={resolve('/(signed-in)/groups/[groupId]', { groupId: group.id })}
					class="group flex min-h-16 items-center gap-4 px-1 py-3 hover:bg-sunken"
				>
					<span class="flex min-w-0 flex-1 flex-col">
						<span class="truncate text-xl font-semibold">{group.name}</span>
						<GroupBalance balance={group.balance ?? 0} currency={group.baseCurrency} />
					</span>
					<ChevronRight
						class="size-5 transition-transform group-hover:translate-x-0.5"
						aria-hidden="true"
					/>
				</a>
			</li>
		{/each}
	</ul>
{/if}
