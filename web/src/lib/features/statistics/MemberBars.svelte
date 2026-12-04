<script lang="ts">
	import { currentMembers, memberLabel, type Group } from '#lib/features/groups/groups.js';
	import { formatMoney } from '#lib/features/money/money.js';
	import { m } from '#lib/paraglide/messages.js';
	import { getLocale } from '#lib/paraglide/runtime.js';

	import type { Statistics } from './statistics.js';

	let { group, statistics, decimals }: { group: Group; statistics: Statistics; decimals: number } =
		$props();

	const locale = getLocale();

	/** Members in the usual order, the user first; members who left after them. */
	const rows = $derived.by(() => {
		const order = currentMembers(group, locale).map((member) => member.id);
		const rank = (id: string) => {
			const index = order.indexOf(id);
			return index === -1 ? order.length : index;
		};
		return statistics.members.toSorted((a, b) => rank(a.memberId) - rank(b.memberId));
	});
	const largest = $derived(
		Math.max(1, ...statistics.members.flatMap((row) => [row.paid, row.share]))
	);

	const SERIES = [
		{ key: 'paid', label: () => m.stats_paid(), color: 'bg-series-1' },
		{ key: 'share', label: () => m.stats_share(), color: 'bg-series-2' }
	] as const;
</script>

<!-- Two series, so a legend; every bar also has its figure beside it. -->
<ul class="flex flex-wrap gap-x-5 gap-y-1 text-sm text-muted" aria-hidden="true">
	{#each SERIES as series (series.key)}
		<li class="flex items-center gap-2">
			<span class={['size-3 rounded-sm', series.color]}></span>
			{series.label()}
		</li>
	{/each}
</ul>

<ul class="mt-4 flex flex-col gap-5">
	{#each rows as row (row.memberId)}
		<li>
			<p class="truncate font-semibold">{memberLabel(group, row.memberId)}</p>
			<dl class="mt-1.5 grid grid-cols-[auto_1fr_auto] items-center gap-x-3 gap-y-1.5">
				{#each SERIES as series (series.key)}
					<dt class="text-sm text-muted">{series.label()}</dt>
					<dd class="h-3" aria-hidden="true">
						<div
							class={['h-full rounded-r', row[series.key] > 0 && 'min-w-0.5', series.color]}
							style:width="{(row[series.key] / largest) * 100}%"
						></div>
					</dd>
					<dd class="text-right font-semibold tabular-nums">
						{formatMoney(row[series.key], statistics.currency, decimals, locale)}
					</dd>
				{/each}
			</dl>
		</li>
	{/each}
</ul>
