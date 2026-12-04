<script lang="ts">
	import { untrack } from 'svelte';

	import { categoryName, type Category } from '#lib/features/categories/categories.js';
	import { today, withPeriodEnd } from '#lib/features/entries/dates.js';
	import { currentMembers, memberLabel, type Group } from '#lib/features/groups/groups.js';
	import { m } from '#lib/paraglide/messages.js';
	import { getLocale } from '#lib/paraglide/runtime.js';

	import {
		PERIODS,
		isPeriod,
		periodOf,
		periodRange,
		type Period,
		type StatisticsFilter
	} from './statistics.js';

	let {
		filter,
		group,
		categories,
		onchange
	}: {
		filter: StatisticsFilter;
		group: Pick<Group, 'members' | 'me'>;
		categories: Category[];
		onchange: (filter: StatisticsFilter) => void;
	} = $props();

	const day = today();

	// Placeholders count like everyone; members who left come last.
	const collator = new Intl.Collator(getLocale(), { sensitivity: 'base' });
	const members = $derived([
		...currentMembers(group, getLocale()),
		...group.members
			.filter((member) => member.removed)
			.toSorted((a, b) => collator.compare(a.displayName, b.displayName))
	]);
	// The period the user picked stays shown while the dates are its own:
	// in January, "this month" and "this year" have the same dates, and
	// "custom" stays while its dates are still open.
	let picked: Period = $state(untrack(() => periodOf(filter, day)));
	const period: Period = $derived(
		picked === 'custom' || isPeriod(filter, picked, day) ? picked : periodOf(filter, day)
	);

	/** What this row sent last, to tell its own changes from others. */
	let sent: StatisticsFilter | null = null;

	function send(next: StatisticsFilter) {
		sent = next;
		onchange(next);
	}

	// The filter changed elsewhere, e.g. through the tab's link to the page
	// without filters: show the period it has.
	$effect(() => {
		const current = { ...filter };
		const own =
			sent !== null &&
			(['member', 'from', 'to', 'category'] as const).every((key) => sent?.[key] === current[key]);
		if (!own) picked = untrack(() => periodOf(current, day));
	});

	const LABELS: Record<Period, () => string> = {
		all: m.period_all,
		'this-month': m.period_this_month,
		'last-month': m.period_last_month,
		'this-year': m.period_this_year,
		'last-year': m.period_last_year,
		'last-12-months': m.period_last_12_months,
		custom: m.period_custom
	};

	function choosePeriod(event: Event & { currentTarget: HTMLSelectElement }) {
		const chosen = event.currentTarget.value as Period;
		picked = chosen;
		if (chosen !== 'custom') send({ ...filter, ...periodRange(chosen, day) });
	}

	function setDate(key: 'from' | 'to') {
		return (event: Event & { currentTarget: HTMLInputElement }) =>
			send(withPeriodEnd(filter, key, event.currentTarget.value));
	}
</script>

<!-- One row above everything it scopes; all sums below follow it. -->
<search class="flex flex-col gap-3">
	<div class="flex flex-wrap items-end gap-3">
		<div class="flex min-w-44 flex-1 flex-col gap-1.5 sm:flex-none">
			<label for="stats-member" class="text-sm font-semibold">{m.stats_scope()}</label>
			<select
				id="stats-member"
				class="field"
				value={filter.member}
				onchange={(event) => send({ ...filter, member: event.currentTarget.value })}
			>
				<option value="">{m.stats_scope_group()}</option>
				{#each members as member (member.id)}
					<option value={member.id}>{memberLabel(group, member.id)}</option>
				{/each}
			</select>
		</div>

		<div class="flex min-w-44 flex-1 flex-col gap-1.5 sm:flex-none">
			<label for="stats-period" class="text-sm font-semibold">{m.stats_period()}</label>
			<select id="stats-period" class="field" value={period} onchange={choosePeriod}>
				{#each [...PERIODS, 'custom' as const] as option (option)}
					<option value={option}>{LABELS[option]()}</option>
				{/each}
			</select>
		</div>

		<div class="flex min-w-44 flex-1 flex-col gap-1.5 sm:flex-none">
			<label for="stats-category" class="text-sm font-semibold">{m.filter_category()}</label>
			<select
				id="stats-category"
				class="field"
				value={filter.category}
				onchange={(event) => send({ ...filter, category: event.currentTarget.value })}
			>
				<option value="">{m.filter_category_any()}</option>
				<option value="none">{m.category_none()}</option>
				{#each categories as category (category.id)}
					<option value={category.id}>{categoryName(category)}</option>
				{/each}
			</select>
		</div>
	</div>

	{#if period === 'custom'}
		<div class="grid grid-cols-2 gap-3 sm:max-w-md">
			<div class="flex flex-col gap-1.5">
				<label for="stats-from" class="text-sm font-semibold">{m.filter_from()}</label>
				<input
					id="stats-from"
					type="date"
					class="field"
					value={filter.from}
					max={filter.to || undefined}
					onchange={setDate('from')}
				/>
			</div>
			<div class="flex flex-col gap-1.5">
				<label for="stats-to" class="text-sm font-semibold">{m.filter_to()}</label>
				<input
					id="stats-to"
					type="date"
					class="field"
					value={filter.to}
					min={filter.from || undefined}
					onchange={setDate('to')}
				/>
			</div>
		</div>
	{/if}
</search>
