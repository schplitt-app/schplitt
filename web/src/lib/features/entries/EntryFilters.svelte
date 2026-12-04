<script lang="ts">
	import Search from '@lucide/svelte/icons/search';
	import SlidersHorizontal from '@lucide/svelte/icons/sliders-horizontal';
	import { untrack } from 'svelte';

	import { categoryName, type Category } from '#lib/features/categories/categories.js';
	import { currentMembers, memberName, type Group } from '#lib/features/groups/groups.js';
	import { withPeriodEnd } from '#lib/features/entries/dates.js';
	import { m } from '#lib/paraglide/messages.js';
	import { getLocale } from '#lib/paraglide/runtime.js';

	import { NO_FILTER, SEARCH_MAX, type EntryFilter } from './entries.js';

	let {
		filter,
		group,
		categories,
		onchange
	}: {
		filter: EntryFilter;
		group: Group;
		categories: Category[];
		onchange: (filter: EntryFilter) => void;
	} = $props();

	const locale = getLocale();
	const SEARCH_DELAY_MS = 300;

	// The field keeps what is typed; the URL follows after a pause, and
	// its answer must not overwrite letters typed meanwhile. Only a reset
	// empties it; the page creates the filters anew for another group.
	let q = $state(untrack(() => filter.q));
	let timer: ReturnType<typeof setTimeout> | undefined;

	const others = $derived(
		[filter.category, filter.member, filter.from, filter.to].filter(Boolean).length
	);
	let expanded = $state(untrack(() => others > 0));

	// Members who left still show in the filter while their entries do.
	const members = $derived([
		...currentMembers(group, locale),
		...group.members.filter((member) => member.removed)
	]);

	function search(event: Event & { currentTarget: HTMLInputElement }) {
		q = event.currentTarget.value;
		clearTimeout(timer);
		timer = setTimeout(() => onchange({ ...filter, q }), SEARCH_DELAY_MS);
	}

	function set(key: Exclude<keyof EntryFilter, 'q'>) {
		return (event: Event & { currentTarget: HTMLInputElement | HTMLSelectElement }) => {
			const value = event.currentTarget.value;
			onchange(
				key === 'from' || key === 'to'
					? withPeriodEnd({ ...filter, q }, key, value)
					: { ...filter, q, [key]: value }
			);
		};
	}

	function reset() {
		clearTimeout(timer);
		q = '';
		onchange(NO_FILTER);
	}
</script>

<search class="flex flex-col gap-3">
	<div class="flex gap-2">
		<label class="relative min-w-0 flex-1">
			<span class="sr-only">{m.filter_search()}</span>
			<Search
				class="pointer-events-none absolute top-1/2 left-3 size-5 -translate-y-1/2"
				aria-hidden="true"
			/>
			<input
				type="search"
				class="field pl-10"
				value={q}
				oninput={search}
				maxlength={SEARCH_MAX}
				placeholder={m.filter_search_placeholder()}
				autocomplete="off"
			/>
		</label>
		<button
			type="button"
			class={['btn-quiet border border-line px-4', expanded && 'bg-sunken']}
			aria-expanded={expanded}
			aria-controls="entry-filters"
			onclick={() => (expanded = !expanded)}
		>
			<SlidersHorizontal class="size-5" aria-hidden="true" />
			<span>{m.filter_toggle()}</span>
			{#if others > 0}
				<span class="rounded-full bg-accent px-2 text-sm text-accent-ink tabular-nums">
					<span aria-hidden="true">{others}</span>
					<span class="sr-only">{m.filter_active({ count: others })}</span>
				</span>
			{/if}
		</button>
	</div>

	<div
		id="entry-filters"
		hidden={!expanded}
		class="grid grid-cols-1 gap-3 rounded-xl border border-line bg-surface p-4 sm:grid-cols-2"
	>
		<label class="flex flex-col gap-1.5">
			<span class="text-sm font-semibold">{m.filter_category()}</span>
			<select class="field" value={filter.category} onchange={set('category')}>
				<option value="">{m.filter_category_any()}</option>
				<option value="none">{m.category_none()}</option>
				{#each categories as category (category.id)}
					<option value={category.id}>{categoryName(category)}</option>
				{/each}
			</select>
		</label>
		<label class="flex flex-col gap-1.5">
			<span class="text-sm font-semibold">{m.filter_member()}</span>
			<select class="field" value={filter.member} onchange={set('member')}>
				<option value="">{m.filter_member_any()}</option>
				{#each members as member (member.id)}
					<option value={member.id}>{memberName(group, member.id)}</option>
				{/each}
			</select>
		</label>
		<label class="flex flex-col gap-1.5">
			<span class="text-sm font-semibold">{m.filter_from()}</span>
			<input
				type="date"
				class="field"
				value={filter.from}
				max={filter.to || undefined}
				onchange={set('from')}
			/>
		</label>
		<label class="flex flex-col gap-1.5">
			<span class="text-sm font-semibold">{m.filter_to()}</span>
			<input
				type="date"
				class="field"
				value={filter.to}
				min={filter.from || undefined}
				onchange={set('to')}
			/>
		</label>
		{#if others > 0 || filter.q}
			<button type="button" class="btn-quiet justify-self-start sm:col-span-2" onclick={reset}>
				{m.filter_reset()}
			</button>
		{/if}
	</div>
</search>
