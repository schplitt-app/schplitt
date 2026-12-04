<script lang="ts">
	import type { Category } from '#lib/features/categories/categories.js';
	import type { Currency } from '#lib/features/currencies/currencies.js';
	import { dayLabel } from '#lib/features/entries/dates.js';
	import type { Group } from '#lib/features/groups/groups.js';
	import { getLocale } from '#lib/paraglide/runtime.js';

	import { byDay, describe, type ActivityPage } from './activity.js';

	let {
		group,
		page,
		categories,
		currencies
	}: {
		group: Group;
		page: ActivityPage;
		categories: Category[];
		currencies: Currency[];
	} = $props();

	const locale = getLocale();
	const currentYear = new Date().getFullYear();
	const days = $derived(
		byDay(
			page.activities.map((activity) =>
				describe({ group, page, categories, currencies, locale }, activity)
			)
		)
	);
</script>

<div class="flex flex-col gap-8">
	{#each days as { day, lines } (day)}
		<section aria-label={dayLabel(day, locale, currentYear)}>
			<h3 class="text-sm font-semibold text-muted">{dayLabel(day, locale, currentYear)}</h3>
			<ul class="mt-2 flex flex-col divide-y divide-line rounded-2xl border border-line bg-surface">
				{#each lines as line (line.id)}
					<li class="px-5 py-3">
						<p class="font-semibold break-words">{line.headline}</p>
						{#if line.summary}
							<p class="break-words text-muted tabular-nums">{line.summary}</p>
						{/if}
						{#if line.changes.length > 0}
							<ul class="mt-1 flex flex-col gap-0.5 text-sm">
								{#each line.changes as change (change.label)}
									<li class="break-words">
										<span class="text-muted">{change.label}:</span>
										<del class="text-muted decoration-muted/60">{change.before}</del>
										<span aria-hidden="true">→</span>
										<ins class="no-underline">{change.after}</ins>
									</li>
								{/each}
							</ul>
						{/if}
						<p class="mt-1 text-sm text-muted">
							<!-- One expression, so the space before the time stays. -->
							{line.by ? `${line.by} · ` : ''}<time>{line.time}</time>
						</p>
					</li>
				{/each}
			</ul>
		</section>
	{/each}
</div>
