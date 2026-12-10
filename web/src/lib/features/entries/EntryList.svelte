<script lang="ts">
	import ArrowRight from '@lucide/svelte/icons/arrow-right';
	import HandCoins from '@lucide/svelte/icons/hand-coins';
	import Paperclip from '@lucide/svelte/icons/paperclip';

	import type { Category } from '#lib/features/categories/categories.js';
	import { categoryName } from '#lib/features/categories/categories.js';
	import CategoryIcon from '#lib/features/categories/CategoryIcon.svelte';
	import { decimalsOf, type Currency } from '#lib/features/currencies/currencies.js';
	import { memberName, type Group } from '#lib/features/groups/groups.js';
	import { formatMoney } from '#lib/features/money/money.js';
	import { m } from '#lib/paraglide/messages.js';
	import { getLocale } from '#lib/paraglide/runtime.js';

	import { dayLabel } from './dates.js';
	import { byDate, partOf, type Entry, type ExpenseEntry, type PaymentEntry } from './entries.js';

	let {
		group,
		categories,
		currencies,
		entries,
		selected = null,
		onopen
	}: {
		group: Group;
		categories: Category[];
		currencies: Currency[];
		entries: Entry[];
		/** The entry open next to the list, highlighted. */
		selected?: string | null;
		onopen: (entry: Entry) => void;
	} = $props();

	const locale = getLocale();
	const year = new Date().getFullYear();
	const days = $derived(byDate(entries));

	function money(minor: number, currency: string): string {
		return formatMoney(minor, currency, decimalsOf(currencies, currency), locale);
	}

	function base(minor: number): string {
		return money(minor, group.baseCurrency);
	}

	function category(entry: ExpenseEntry): Category | undefined {
		return categories.find((candidate) => candidate.id === entry.categoryId);
	}

	/** Who it is, "Du" for the user. */
	function who(id: string): string {
		return id === group.me ? m.member_you() : memberName(group, id);
	}

	/** What the expense means for the user, in the base currency. */
	function mine(entry: ExpenseEntry): { text: string; tone: 'gets' | 'owes' | 'muted' } {
		const { paid, share } = partOf(entry, group.me);
		const back = paid - share;
		if (back > 0) return { text: m.entry_you_get({ amount: base(back) }), tone: 'gets' };
		if (paid > 0 && back < 0)
			return { text: m.entry_you_owe({ amount: base(-back) }), tone: 'owes' };
		if (paid > 0) return { text: m.entry_your_share({ amount: base(share) }), tone: 'muted' };
		return share > 0
			? { text: m.entry_your_share({ amount: base(share) }), tone: 'owes' }
			: { text: m.entry_not_involved(), tone: 'muted' };
	}

	/** "Alice hat bezahlt", "Du und Bruno habt bezahlt" or "3 Personen haben bezahlt". */
	function paidLabel(entry: ExpenseEntry): string {
		const payers = entry.payers.map((payer) => payer.memberId);
		if (payers.length === 0) return '';
		if (payers.length > 2) return m.entry_paid_by_count({ count: payers.length });
		const others = payers.filter((id) => id !== group.me).map((id) => memberName(group, id));
		const paidByMe = others.length < payers.length;
		if (others.length === 0) return m.entry_paid_by_you();
		if (paidByMe) return m.entry_paid_by_you_and({ name: others[0] });
		if (others.length === 1) return m.entry_paid_by({ name: others[0] });
		return m.entry_paid_by_two({ first: others[0], second: others[1] });
	}

	/** "Bruno an Alice" for screen readers, with "Du" and "dich" for the user. */
	function paymentLabel(entry: PaymentEntry): string {
		const from = memberName(group, entry.fromMemberId);
		const to = memberName(group, entry.toMemberId);
		if (entry.fromMemberId === group.me) return m.entry_payment_you_to({ to });
		if (entry.toMemberId === group.me) return m.entry_payment_to_you({ from });
		return m.entry_payment_from_to({ from, to });
	}
</script>

<ol class="flex flex-col gap-6">
	{#each days as day (day.date)}
		<li>
			<h3 class="text-sm font-semibold text-muted">{dayLabel(day.date, locale, year)}</h3>
			<ul class="mt-2 divide-y divide-line border-y border-line">
				{#each day.entries as entry (entry.id)}
					<li>
						<button
							type="button"
							aria-current={selected === entry.id ? 'true' : undefined}
							class={[
								'flex min-h-16 w-full cursor-pointer items-center gap-3 px-1 py-2.5 text-left hover:bg-sunken',
								selected === entry.id && 'bg-sunken shadow-[inset_3px_0_0_var(--color-accent)]'
							]}
							onclick={() => onopen(entry)}
						>
							{#if entry.type === 'expense'}
								{@const own = mine(entry)}
								{@const expenseCategory = category(entry)}
								<span
									class="grid size-10 shrink-0 place-items-center rounded-full bg-sunken text-accent"
									title={expenseCategory ? categoryName(expenseCategory) : m.category_none()}
								>
									<CategoryIcon category={expenseCategory} />
								</span>
								<span class="flex min-w-0 flex-1 flex-col">
									<span class="truncate text-lg font-semibold">{entry.title}</span>
									<span class="flex min-w-0 items-center gap-2 text-sm text-muted">
										<span class="truncate">{paidLabel(entry)}</span>
										{#if (entry.receiptCount ?? 0) > 0}
											<span class="flex shrink-0 items-center gap-0.5">
												<Paperclip class="size-3.5" aria-hidden="true" />
												<span aria-hidden="true">{entry.receiptCount ?? 0}</span>
												<span class="sr-only"
													>{m.receipt_count({ count: entry.receiptCount ?? 0 })}</span
												>
											</span>
										{/if}
									</span>
								</span>
								<span class="flex shrink-0 flex-col items-end text-right">
									<span class="font-semibold tabular-nums">{base(entry.baseAmount)}</span>
									{#if entry.currency !== group.baseCurrency}
										<span class="text-xs text-muted tabular-nums">
											{m.entry_original_amount({ amount: money(entry.amount, entry.currency) })}
										</span>
									{/if}
									<span
										class={[
											'text-sm tabular-nums',
											own.tone === 'gets' && 'text-gets',
											own.tone === 'owes' && 'text-owes',
											own.tone === 'muted' && 'text-muted'
										]}>{own.text}</span
									>
								</span>
							{:else}
								<span
									class="grid size-10 shrink-0 place-items-center rounded-full bg-accent-soft text-accent"
								>
									<HandCoins class="size-5" aria-hidden="true" />
								</span>
								<span class="flex min-w-0 flex-1 flex-col">
									<span class="text-sm text-muted">{m.entry_payment()}</span>
									<span class="flex min-w-0 items-center gap-1.5 font-semibold">
										<span class="sr-only">{paymentLabel(entry)}</span>
										<span class="truncate" aria-hidden="true">{who(entry.fromMemberId)}</span>
										<ArrowRight class="size-4 shrink-0 text-muted" aria-hidden="true" />
										<span class="truncate" aria-hidden="true">{who(entry.toMemberId)}</span>
									</span>
									{#if entry.note}
										<span class="truncate text-sm text-muted">{entry.note}</span>
									{/if}
								</span>
								<span class="flex shrink-0 flex-col items-end text-right">
									<span class="font-semibold tabular-nums">{base(entry.baseAmount)}</span>
									{#if entry.currency !== group.baseCurrency}
										<span class="text-xs text-muted tabular-nums">
											{m.entry_original_amount({ amount: money(entry.amount, entry.currency) })}
										</span>
									{/if}
								</span>
							{/if}
						</button>
					</li>
				{/each}
			</ul>
		</li>
	{/each}
</ol>
