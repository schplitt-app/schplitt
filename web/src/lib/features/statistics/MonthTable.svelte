<script lang="ts">
	import { formatMoney } from '#lib/features/money/money.js';
	import { m } from '#lib/paraglide/messages.js';
	import { getLocale } from '#lib/paraglide/runtime.js';

	import { monthLabel, type MonthSum } from './statistics.js';

	let { months, currency, decimals }: { months: MonthSum[]; currency: string; decimals: number } =
		$props();

	const locale = getLocale();
</script>

<!-- The chart's twin: every value, without hovering. -->
<table class="w-full text-left">
	<thead class="text-sm text-muted">
		<tr class="border-b border-line">
			<th scope="col" class="py-2 font-semibold">{m.stats_month()}</th>
			<th scope="col" class="py-2 text-right font-semibold">{m.stats_amount()}</th>
		</tr>
	</thead>
	<tbody>
		{#each months as sum (sum.month)}
			<tr class="border-b border-line">
				<th scope="row" class="py-2 font-normal">{monthLabel(sum.month, locale)}</th>
				<td class="py-2 text-right tabular-nums">
					{formatMoney(sum.amount, currency, decimals, locale)}
				</td>
			</tr>
		{/each}
	</tbody>
</table>
