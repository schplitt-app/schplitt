<script lang="ts">
	import CategoryIcon from '#lib/features/categories/CategoryIcon.svelte';
	import { categoryName, type Category } from '#lib/features/categories/categories.js';
	import { formatMoney } from '#lib/features/money/money.js';
	import { m } from '#lib/paraglide/messages.js';
	import { getLocale } from '#lib/paraglide/runtime.js';

	import { percentOf, type Statistics } from './statistics.js';

	let {
		statistics,
		categories,
		decimals
	}: { statistics: Statistics; categories: Category[]; decimals: number } = $props();

	const locale = getLocale();
	// The server sends them largest first.
	const largest = $derived(statistics.categories[0]?.amount ?? 0);

	function categoryOf(id: string | null): Category | undefined {
		return id === null ? undefined : categories.find((category) => category.id === id);
	}
</script>

<!-- Ranked bars in one hue: the length compares, the figures beside them read exactly. -->
<ul class="flex flex-col gap-4">
	{#each statistics.categories as sum (sum.categoryId ?? 'none')}
		{@const category = categoryOf(sum.categoryId)}
		<li class="flex flex-col gap-1.5">
			<div class="flex items-baseline justify-between gap-3">
				<span class="flex min-w-0 items-center gap-2">
					<CategoryIcon {category} class="size-5 shrink-0 self-center" />
					<span class="truncate">{category ? categoryName(category) : m.category_none()}</span>
				</span>
				<span class="flex shrink-0 items-baseline gap-3">
					<span class="font-semibold tabular-nums">
						{formatMoney(sum.amount, statistics.currency, decimals, locale)}
					</span>
					<span class="w-12 text-right text-sm text-muted tabular-nums">
						{percentOf(sum.amount, statistics.total, locale)}
					</span>
				</span>
			</div>
			<div class="h-3" aria-hidden="true">
				<div
					class="h-full min-w-0.5 rounded-r bg-series-1"
					style:width="{(sum.amount / largest) * 100}%"
				></div>
			</div>
		</li>
	{/each}
</ul>
