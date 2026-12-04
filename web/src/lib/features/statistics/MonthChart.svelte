<script lang="ts">
	import { BarChart, Tooltip, type ChartState } from 'layerchart';

	import { formatMoney } from '#lib/features/money/money.js';
	import { m } from '#lib/paraglide/messages.js';
	import { getLocale } from '#lib/paraglide/runtime.js';

	import { axisMoney, monthLabel, type MonthSum } from './statistics.js';

	let { months, currency, decimals }: { months: MonthSum[]; currency: string; decimals: number } =
		$props();

	const locale = getLocale();
	/** Widest a column gets; the rest of its band stays air. */
	const MAX_BAR = 24;
	/** Room one month label needs on the axis. */
	const LABEL_WIDTH = 64;

	let context: ChartState<MonthSum> | undefined = $state();

	const bandwidth = $derived(
		(context?.xScale as { bandwidth?: () => number } | undefined)?.bandwidth?.() ?? 0
	);
	const inset = $derived(Math.max(0, (bandwidth - MAX_BAR) / 2));
	/** Every month's label if they fit, otherwise every second, third … */
	const step = $derived(
		Math.ceil(months.length / Math.max(1, Math.floor((context?.width ?? 0) / LABEL_WIDTH)))
	);
</script>

<!-- The table below says the same for screen readers and keyboards. -->
<div class="h-64" aria-hidden="true">
	<BarChart
		bind:context
		data={months}
		x="month"
		y="amount"
		bandPadding={0.2}
		padding={{ left: 56, right: 4, bottom: 24, top: 8 }}
		rule={false}
		props={{
			bars: { rounded: 'top', radius: 4, strokeWidth: 0, insets: { x: inset } },
			xAxis: {
				ticks: (scale) => scale.domain().filter((_: string, index: number) => index % step === 0),
				format: (month: string) => monthLabel(month, locale, true)
			},
			yAxis: {
				// Only whole minor units: a scale over a few cents ticks between them.
				ticks: (scale) => scale.ticks?.(4).filter(Number.isInteger),
				format: (minor: number) => axisMoney(minor, currency, decimals, locale)
			}
		}}
	>
		{#snippet tooltip({ context })}
			<Tooltip.Root {context}>
				{#snippet children({ data })}
					<Tooltip.Header>{monthLabel(data.month, locale)}</Tooltip.Header>
					<Tooltip.List>
						<Tooltip.Item
							label={m.stats_amount()}
							value={formatMoney(data.amount, currency, decimals, locale)}
							color="var(--color-series-1)"
						/>
					</Tooltip.List>
				{/snippet}
			</Tooltip.Root>
		{/snippet}
	</BarChart>
</div>
