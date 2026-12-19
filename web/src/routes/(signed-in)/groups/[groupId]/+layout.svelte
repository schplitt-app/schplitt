<script lang="ts">
	import { resolve } from '$app/paths';
	import { page } from '$app/state';
	import ArrowLeft from '@lucide/svelte/icons/arrow-left';

	import { currencyName } from '#lib/features/currencies/currencies.js';
	import GroupActions from '#lib/features/groups/GroupActions.svelte';
	import GroupNav from '#lib/features/groups/GroupNav.svelte';
	import { rememberGroup } from '#lib/features/groups/last-group.js';
	import { m } from '#lib/paraglide/messages.js';
	import { getLocale } from '#lib/paraglide/runtime.js';

	import type { LayoutProps } from './$types';

	let { data, children }: LayoutProps = $props();

	// Wide screens start with the group opened last.
	$effect(() => {
		if (data.group) rememberGroup(data.group.id);
	});

	// The entries get a third column from 1280 px and the statistics put
	// their parts side by side, as do the settings; the other pages stay
	// readable at one column's width.
	// The activity and the settings are a level below the tabs: their own
	// heading instead of the group's, and the way back leads to the tab
	// they were opened from.
	const subpage = $derived(
		page.route.id === '/(signed-in)/groups/[groupId]/activity'
			? m.nav_activity()
			: page.route.id === '/(signed-in)/groups/[groupId]/settings'
				? m.nav_settings()
				: null
	);
	/** The tab shown last, with its filters, for the way back. */
	let lastTab: { groupId: string; routeId: string | null; query: string } | null = $state(null);
	$effect(() => {
		if (data.group && !subpage) {
			lastTab = {
				groupId: data.group.id,
				routeId: page.route.id,
				query: page.url.searchParams.toString()
			};
		}
	});
	const backHref = $derived.by(() => {
		const groupId = data.group?.id ?? '';
		const tab = lastTab?.groupId === groupId ? lastTab : null;
		switch (tab?.routeId) {
			case '/(signed-in)/groups/[groupId]/statistics':
				return tab.query
					? resolve(`/(signed-in)/groups/[groupId]/statistics?${tab.query}`, { groupId })
					: resolve('/(signed-in)/groups/[groupId]/statistics', { groupId });
			case '/(signed-in)/groups/[groupId]/balances':
				return resolve('/(signed-in)/groups/[groupId]/balances', { groupId });
			case '/(signed-in)/groups/[groupId]/members':
				return resolve('/(signed-in)/groups/[groupId]/members', { groupId });
			default:
				return tab?.query
					? resolve(`/(signed-in)/groups/[groupId]?${tab.query}`, { groupId })
					: resolve('/(signed-in)/groups/[groupId]', { groupId });
		}
	});

	const wide = $derived(
		page.route.id === '/(signed-in)/groups/[groupId]' ||
			page.route.id === '/(signed-in)/groups/[groupId]/statistics' ||
			page.route.id === '/(signed-in)/groups/[groupId]/settings'
	);
</script>

{#if data.group}
	{@const group = data.group}

	{#if subpage}
		<a
			href={backHref}
			class="-ml-2 inline-flex min-h-11 max-w-full items-center gap-2 rounded-full px-2 text-muted hover:text-ink print:hidden"
		>
			<ArrowLeft class="size-4 shrink-0" aria-hidden="true" />
			<span class="truncate">{group.name}</span>
		</a>

		<header class="mt-2 flex items-start justify-between gap-4 print:hidden">
			<h1
				class="min-w-0 text-4xl leading-none font-extrabold tracking-tight break-words hyphens-auto [font-stretch:75%] sm:text-5xl"
			>
				{subpage}
			</h1>
			<GroupActions groupId={group.id} {backHref} />
		</header>
	{:else}
		<a
			href={resolve('/(signed-in)')}
			class="-ml-2 inline-flex min-h-11 items-center gap-2 rounded-full px-2 text-muted hover:text-ink lg:hidden print:hidden"
		>
			<ArrowLeft class="size-4" aria-hidden="true" />
			{m.group_back()}
		</a>

		<header class="mt-4 lg:mt-0 print:hidden">
			<div class="flex items-start justify-between gap-4">
				<h1
					class="min-w-0 text-5xl leading-none font-extrabold tracking-tight break-words [font-stretch:75%] sm:text-6xl"
				>
					{group.name}
				</h1>
				<GroupActions groupId={group.id} {backHref} />
			</div>
			<p class="mt-3 text-muted">
				{m.group_settles_in({
					currency: `${currencyName(group.baseCurrency, getLocale())} (${group.baseCurrency})`
				})}
			</p>
		</header>

		<div class="mt-6 print:hidden">
			<GroupNav groupId={group.id} />
		</div>
	{/if}

	<div class={wide ? undefined : 'max-w-3xl print:max-w-none'}>
		<!-- A page starts afresh for another group: nothing opened in one,
		such as an expense next to the list, stays open in the next. -->
		{#key group.id}
			{@render children()}
		{/key}
	</div>
{/if}
