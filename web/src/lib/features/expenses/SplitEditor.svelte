<script lang="ts">
	import Lock from '@lucide/svelte/icons/lock';
	import LockOpen from '@lucide/svelte/icons/lock-open';
	import { untrack } from 'svelte';

	import type { Member } from '#lib/features/groups/groups.js';
	import { formatMoney } from '#lib/features/money/money.js';
	import { m } from '#lib/paraglide/messages.js';
	import { getLocale } from '#lib/paraglide/runtime.js';

	import {
		HUNDRED_PERCENT,
		SPLIT_METHODS,
		fillOpen,
		type SplitField,
		type SplitMethod,
		type SplitPreview,
		type SplitValues
	} from './split.js';

	let {
		members,
		names,
		method = $bindable(),
		values = $bindable(),
		preview,
		amount,
		currency,
		decimals,
		showErrors,
		disabled = false
	}: {
		members: Member[];
		names: (id: string) => string;
		method: SplitMethod;
		values: SplitValues;
		/** Null while the amount is not valid. */
		preview: SplitPreview | null;
		/** The expense's amount in minor units; null while it is not valid. */
		amount: number | null;
		currency: string;
		decimals: number;
		showErrors: boolean;
		disabled?: boolean;
	} = $props();

	const locale = getLocale();

	const LABELS: Record<SplitMethod, () => string> = {
		equal: m.split_equal,
		shares: m.split_shares,
		percent: m.split_percent,
		exact: m.split_exact
	};
	const HINTS: Record<SplitMethod, () => string> = {
		equal: m.split_equal_hint,
		shares: m.split_shares_hint,
		percent: m.split_percent_hint,
		exact: m.split_exact_hint
	};

	// Open values split equally what the locked ones leave and follow the
	// amount and who takes part; a value typed is locked (for shares too,
	// which have no lock button: open shares are 1 each). A stored expense
	// starts with its values locked (ExpenseForm). Values and locks of a
	// method come back when it is chosen again.
	const typed: Partial<Record<SplitMethod, Record<string, SplitField>>> = {};
	let shown = untrack(() => method);

	function choose(next: SplitMethod) {
		typed[shown] = Object.fromEntries(
			Object.entries(values).map(([id, { value, locked }]) => [id, { value, locked }])
		);
		shown = next;
		const saved = typed[next];
		for (const [id, entry] of Object.entries(values)) {
			entry.value = saved?.[id]?.value ?? '';
			entry.locked = (saved?.[id]?.locked ?? false) && entry.on;
		}
	}

	/** Whether the lock shows: for values that have to add up. */
	const lockable = $derived(method === 'percent' || method === 'exact');

	// Before the DOM updates, so the preview never shows stale values.
	$effect.pre(() => {
		const sharing = members.filter((member) => values[member.id].on);
		const filled = fillOpen(
			method,
			amount,
			sharing.map((member) => values[member.id]),
			decimals,
			locale
		);
		untrack(() => {
			sharing.forEach((member, index) => {
				const entry = values[member.id];
				if (entry.value !== filled[index]) entry.value = filled[index];
			});
		});
	});

	/** Who stops sharing loses value and lock; who joins gets an open value. */
	function toggle(entry: SplitField) {
		entry.locked = false;
		entry.value = '';
	}

	function valueLabel(name: string): string {
		switch (method) {
			case 'shares':
				return m.split_value_shares({ name });
			case 'percent':
				return m.split_value_percent({ name });
			default:
				return m.split_value_exact({ name });
		}
	}

	function percent(basisPoints: number): string {
		return new Intl.NumberFormat(locale, { maximumFractionDigits: 2 }).format(
			Math.abs(basisPoints) / (HUNDRED_PERCENT / 100)
		);
	}

	function money(minor: number): string {
		return formatMoney(Math.abs(minor), currency, decimals, locale);
	}

	const problem = $derived.by(() => {
		if (!preview || preview.ok) return null;
		switch (preview.problem) {
			case 'no_participants':
				return m.split_no_participants();
			case 'invalid_value':
				return showErrors
					? m.split_invalid_value({ names: preview.members.map(names).join(', ') })
					: null;
			case 'zero_value':
				return m.split_zero_value({ names: preview.members.map(names).join(', ') });
			case 'percent_sum':
				return preview.missing > 0
					? m.split_percent_open({ percent: percent(preview.missing) })
					: m.split_percent_over({ percent: percent(preview.missing) });
			case 'exact_sum':
				return preview.missing > 0
					? m.split_exact_open({ amount: money(preview.missing) })
					: m.split_exact_over({ amount: money(preview.missing) });
		}
	});
</script>

<fieldset class="flex flex-col gap-3" {disabled}>
	<legend class="font-semibold">{m.split()}</legend>
	<div class="grid grid-cols-4 gap-1 rounded-full bg-sunken p-1">
		{#each SPLIT_METHODS as option (option)}
			<label
				class={[
					'flex min-h-10 cursor-pointer items-center justify-center rounded-full px-2 text-sm font-semibold has-focus-visible:outline-2 has-focus-visible:outline-accent',
					method === option ? 'bg-surface shadow-sm' : 'text-muted hover:text-ink'
				]}
			>
				<input
					type="radio"
					class="sr-only"
					name="split-method"
					value={option}
					bind:group={method}
					onchange={() => choose(option)}
				/>
				{LABELS[option]()}
			</label>
		{/each}
	</div>
	<p class="text-sm text-muted">{HINTS[method]()}</p>

	<ul class="divide-y divide-line border-y border-line" aria-label={m.split_participants()}>
		{#each members as member (member.id)}
			{@const entry = values[member.id]}
			{@const share = preview?.ok ? preview.shares.get(member.id) : undefined}
			<li class="flex min-h-12 items-center gap-3 py-1.5">
				<label class="flex min-w-0 flex-1 cursor-pointer items-center gap-3">
					<input
						type="checkbox"
						class="size-5 shrink-0 accent-accent"
						bind:checked={entry.on}
						onchange={() => toggle(entry)}
					/>
					<span class="truncate">{names(member.id)}</span>
				</label>
				{#if method !== 'equal' && entry.on}
					<span class="flex items-center gap-1.5">
						<input
							class="field w-24 text-right tabular-nums"
							inputmode={method === 'shares' ? 'numeric' : 'decimal'}
							autocomplete="off"
							aria-label={valueLabel(names(member.id))}
							aria-invalid={preview?.ok === false &&
								((showErrors && preview.problem === 'invalid_value') ||
									preview.problem === 'zero_value') &&
								preview.members.includes(member.id)}
							value={entry.value}
							oninput={(event) => {
								// In one handler, so the value is never filled in unlocked.
								entry.locked = true;
								entry.value = event.currentTarget.value;
							}}
							onblur={() => {
								// Left empty, it takes its open part again.
								if (entry.value.trim() === '') entry.locked = false;
							}}
						/>
						{#if method === 'percent'}<span class="text-muted" aria-hidden="true">%</span>{/if}
						{#if lockable}
							<button
								type="button"
								class={[
									'flex size-9 shrink-0 items-center justify-center rounded-full hover:bg-sunken',
									entry.locked ? 'text-accent' : 'text-muted'
								]}
								aria-label={m.split_lock({ name: names(member.id) })}
								aria-pressed={entry.locked}
								title={entry.locked ? m.split_unlock_hint() : m.split_lock_hint()}
								onclick={() => (entry.locked = !entry.locked)}
							>
								{#if entry.locked}<Lock class="size-4" />{:else}<LockOpen class="size-4" />{/if}
							</button>
						{/if}
					</span>
				{/if}
				<span class="w-24 shrink-0 text-right text-muted tabular-nums">
					{share !== undefined && entry.on ? money(share) : ''}
				</span>
			</li>
		{/each}
	</ul>
	{#if problem}
		<p class="text-sm text-danger" aria-live="polite">{problem}</p>
	{/if}
</fieldset>
