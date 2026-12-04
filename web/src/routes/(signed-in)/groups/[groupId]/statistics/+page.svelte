<script lang="ts">
	import { goto } from '$app/navigation';
	import { resolve } from '$app/paths';
	import { navigating } from '$app/state';

	import { decimalsOf } from '#lib/features/currencies/currencies.js';
	import { today } from '#lib/features/entries/dates.js';
	import { memberName } from '#lib/features/groups/groups.js';
	import { formatMoney } from '#lib/features/money/money.js';
	import CategoryBars from '#lib/features/statistics/CategoryBars.svelte';
	import MemberBars from '#lib/features/statistics/MemberBars.svelte';
	import MonthChart from '#lib/features/statistics/MonthChart.svelte';
	import MonthTable from '#lib/features/statistics/MonthTable.svelte';
	import StatisticsFilters from '#lib/features/statistics/StatisticsFilters.svelte';
	import {
		fillMonths,
		narrowsExpenses,
		statisticsFilterToParams,
		type StatisticsFilter
	} from '#lib/features/statistics/statistics.js';
	import { m } from '#lib/paraglide/messages.js';
	import { getLocale } from '#lib/paraglide/runtime.js';

	import type { PageProps } from './$types';

	let { data }: PageProps = $props();

	const locale = getLocale();
	const route = '/(signed-in)/groups/[groupId]/statistics';
	// Refetching keeps the last sums, faded, instead of a jump.
	const loading = $derived(navigating.to?.route.id === route);

	const decimals = $derived(
		data.statistics ? decimalsOf(data.currencies, data.statistics.currency) : 2
	);
	const months = $derived(
		data.statistics ? fillMonths(data.statistics.months, data.filter, today()) : []
	);
	const filtered = $derived(narrowsExpenses(data.filter));

	function money(amount: number): string {
		return data.statistics ? formatMoney(amount, data.statistics.currency, decimals, locale) : '';
	}

	function changeFilter(filter: StatisticsFilter) {
		if (!data.group) return;
		const params = statisticsFilterToParams(filter);
		const groupId = data.group.id;
		const target =
			params.size > 0
				? resolve(`/(signed-in)/groups/[groupId]/statistics?${params}`, { groupId })
				: resolve(route, { groupId });
		// Keeps focus and scroll on the control just changed.
		goto(target, { replace: true, reset: false });
	}
</script>

<svelte:head>
	{#if data.group}
		<title>{m.nav_statistics()} – {data.group.name} – {m.app_name()}</title>
	{/if}
</svelte:head>

{#if data.group && data.statistics}
	{@const group = data.group}
	{@const statistics = data.statistics}
	{@const member = data.filter.member}
	{@const mine = member === group.me}
	{@const name = memberName(group, member)}
	{@const paid = money(statistics.members.find((row) => row.memberId === member)?.paid ?? 0)}

	<div class="mt-8">
		{#key group.id}
			<StatisticsFilters
				filter={data.filter}
				{group}
				categories={data.categories}
				onchange={changeFilter}
			/>
		{/key}
	</div>

	<div class={['mt-8 transition-opacity', loading && 'opacity-60']} aria-busy={loading}>
		<section aria-labelledby="stats-total">
			<h2 id="stats-total" class="text-muted">
				{!member
					? m.stats_total_group()
					: mine
						? m.stats_total_me()
						: m.stats_total_member({ name })}
			</h2>
			<p class="mt-1 text-5xl font-bold">{money(statistics.total)}</p>
			{#if member}
				<p class="mt-2 text-muted">
					{mine ? m.stats_paid_me({ amount: paid }) : m.stats_paid_member({ name, amount: paid })}
				</p>
			{/if}
		</section>

		{#if statistics.total === 0}
			<p class="mt-6 max-w-prose text-lg text-muted">
				{filtered ? m.stats_none_match() : m.stats_empty()}
			</p>
		{:else}
			<!-- Side by side on wide screens, so the page fits without scrolling. -->
			<div class="mt-10 grid gap-10 lg:grid-cols-2 2xl:grid-cols-3">
				<section class="min-w-0" aria-labelledby="stats-categories">
					<h2 id="stats-categories" class="text-xl font-bold">{m.stats_categories_title()}</h2>
					<div class="mt-4">
						<CategoryBars {statistics} categories={data.categories} {decimals} />
					</div>
				</section>

				<section class="min-w-0" aria-labelledby="stats-months">
					<h2 id="stats-months" class="text-xl font-bold">{m.stats_months_title()}</h2>
					<div class="mt-4">
						<MonthChart {months} currency={statistics.currency} {decimals} />
					</div>
					<details class="mt-3">
						<summary class="cursor-pointer text-sm font-semibold text-muted">
							{m.stats_table()}
						</summary>
						<div class="mt-2">
							<MonthTable {months} currency={statistics.currency} {decimals} />
						</div>
					</details>
				</section>

				{#if !member}
					<section class="min-w-0" aria-labelledby="stats-members">
						<h2 id="stats-members" class="text-xl font-bold">{m.stats_members_title()}</h2>
						<p class="mt-1 max-w-prose text-muted">{m.stats_members_hint()}</p>
						<div class="mt-4">
							<MemberBars {group} {statistics} {decimals} />
						</div>
					</section>
				{/if}
			</div>
		{/if}
	</div>
{/if}
