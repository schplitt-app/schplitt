<script lang="ts">
	import ArrowRight from '@lucide/svelte/icons/arrow-right';

	import { balanceRows, type Balances } from '#lib/features/balances/balances.js';
	import type { Category } from '#lib/features/categories/categories.js';
	import { currencyName, decimalsOf, type Currency } from '#lib/features/currencies/currencies.js';
	import { shortDate, today } from '#lib/features/entries/dates.js';
	import type { Entry } from '#lib/features/entries/entries.js';
	import { memberName, type Group } from '#lib/features/groups/groups.js';
	import { formatMoney } from '#lib/features/money/money.js';
	import { m } from '#lib/paraglide/messages.js';
	import { getLocale } from '#lib/paraglide/runtime.js';

	import {
		entryCategory,
		entryDate,
		entryDescription,
		oldestFirst,
		payerNames,
		period,
		totalSpent
	} from './export.js';

	let {
		group,
		balances,
		categories,
		currencies,
		entries
	}: {
		group: Group;
		balances: Balances;
		categories: Category[];
		currencies: Currency[];
		entries: Entry[];
	} = $props();

	const locale = getLocale();
	const base = $derived(group.baseCurrency);
	const baseDecimals = $derived(decimalsOf(currencies, base));
	const rows = $derived(oldestFirst(entries));
	const span = $derived(period(entries));
	const members = $derived(balanceRows(group, balances, locale));

	function baseMoney(minor: number): string {
		return formatMoney(minor, base, baseDecimals, locale);
	}

	function money(minor: number, currency: string): string {
		return formatMoney(minor, currency, decimalsOf(currencies, currency), locale);
	}

	/** The members' shares of an expense, e.g. "Mia 12,50 € · Bruno 12,50 €". */
	function shares(entry: Entry): string {
		if (entry.type !== 'expense') return '';
		return entry.shares
			.map((share) => `${memberName(group, share.memberId)} ${baseMoney(share.baseAmount)}`)
			.join(' · ');
	}
</script>

<article class="flex flex-col gap-10 print:gap-6 print:text-sm">
	<header>
		<p class="text-sm font-semibold tracking-wide text-muted uppercase">{m.report_title()}</p>
		<h1 class="mt-1 text-3xl font-extrabold tracking-tight break-words">{group.name}</h1>
		<p class="mt-3 text-muted">
			{m.group_settles_in({ currency: `${currencyName(base, locale)} (${base})` })}
		</p>
		<dl class="mt-1 grid grid-cols-[auto_1fr] gap-x-4 gap-y-1 text-muted">
			{#if span}
				<dt>{m.stats_period()}</dt>
				<dd>
					{m.report_period({ from: shortDate(span.from, locale), to: shortDate(span.to, locale) })}
				</dd>
			{/if}
			<dt>{m.stats_total_group()}</dt>
			<dd class="tabular-nums">{baseMoney(totalSpent(entries))}</dd>
		</dl>
		<p class="mt-1 text-sm text-muted">
			{m.report_created({ date: shortDate(today(), locale) })}
		</p>
	</header>

	<section aria-labelledby="report-transfers">
		<h2 id="report-transfers" class="text-xl font-bold">{m.transfers_title()}</h2>
		{#if balances.transfers.length === 0}
			<p class="mt-2 text-muted">{m.transfers_none()}</p>
		{:else}
			<ul class="mt-3 flex flex-col gap-1">
				{#each balances.transfers as transfer (`${transfer.fromMemberId}-${transfer.toMemberId}`)}
					<li class="flex flex-wrap items-center gap-x-2 break-inside-avoid">
						<span class="font-semibold">{memberName(group, transfer.fromMemberId)}</span>
						<ArrowRight class="size-4 text-muted" aria-hidden="true" />
						<span class="sr-only">{m.transfer_pays()}</span>
						<span class="font-semibold">{memberName(group, transfer.toMemberId)}</span>
						<span class="ml-auto font-bold tabular-nums">{baseMoney(transfer.amount)}</span>
					</li>
				{/each}
			</ul>
		{/if}
	</section>

	<section aria-labelledby="report-balances">
		<h2 id="report-balances" class="text-xl font-bold">{m.balances_title()}</h2>
		<table class="mt-3 w-full">
			<tbody>
				{#each members as row (row.memberId)}
					<tr class="border-b border-line break-inside-avoid">
						<th scope="row" class="py-1 text-left font-normal">{memberName(group, row.memberId)}</th
						>
						<td
							class={[
								'py-1 text-right font-semibold tabular-nums',
								row.amount > 0 && 'text-gets',
								row.amount < 0 && 'text-owes'
							]}>{baseMoney(row.amount)}</td
						>
					</tr>
				{/each}
			</tbody>
		</table>
	</section>

	<section aria-labelledby="report-entries">
		<h2 id="report-entries" class="text-xl font-bold">{m.report_entries()}</h2>
		{#if rows.length === 0}
			<p class="mt-2 text-muted">{m.report_no_entries()}</p>
		{:else}
			<div class="-mx-4 mt-3 overflow-x-auto px-4 print:mx-0 print:overflow-visible print:px-0">
				<table class="w-full min-w-xl text-sm print:min-w-0 print:text-xs">
					<thead class="border-b-2 border-line text-left text-muted">
						<tr>
							<th scope="col" class="py-2 pr-3 font-semibold">{m.export_column_date()}</th>
							<th scope="col" class="py-2 pr-3 font-semibold">
								{m.export_column_description()}
							</th>
							<th scope="col" class="py-2 pr-3 font-semibold whitespace-nowrap">
								{m.export_column_paid_by()}
							</th>
							<th scope="col" class="py-2 text-right font-semibold">
								{m.export_column_amount()}
							</th>
						</tr>
					</thead>
					<tbody>
						{#each rows as entry (entry.id)}
							{@const category = entryCategory(entry, categories)}
							<tr class="border-b border-line align-top break-inside-avoid">
								<td class="py-2 pr-3 whitespace-nowrap tabular-nums">
									{shortDate(entryDate(entry), locale)}
								</td>
								<td class="py-2 pr-3">
									<span class="font-semibold break-words">{entryDescription(entry, group)}</span>
									<span class="block text-muted">
										{entry.type === 'expense'
											? [category, shares(entry)].filter(Boolean).join(' – ')
											: m.entry_payment()}
									</span>
									{#if entry.note}
										<span class="block break-words text-muted italic">{entry.note}</span>
									{/if}
								</td>
								<td class="py-2 pr-3">{payerNames(entry, group)}</td>
								<td class="py-2 text-right whitespace-nowrap tabular-nums">
									{money(entry.amount, entry.currency)}
									{#if entry.currency !== base}
										<span class="block text-muted">{baseMoney(entry.baseAmount)}</span>
									{/if}
								</td>
							</tr>
						{/each}
					</tbody>
				</table>
			</div>
		{/if}
	</section>
</article>
