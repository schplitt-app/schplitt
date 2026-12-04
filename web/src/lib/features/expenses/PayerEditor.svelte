<script lang="ts">
	import Lock from '@lucide/svelte/icons/lock';
	import LockOpen from '@lucide/svelte/icons/lock-open';
	import { untrack } from 'svelte';

	import type { Member } from '#lib/features/groups/groups.js';
	import { formatMoney } from '#lib/features/money/money.js';
	import { m } from '#lib/paraglide/messages.js';
	import { getLocale } from '#lib/paraglide/runtime.js';

	import { fillOpen, type SplitPreview, type SplitValues } from './split.js';

	let {
		members,
		names,
		several = $bindable(),
		payerId = $bindable(),
		values = $bindable(),
		preview,
		amount,
		currency,
		decimals,
		showErrors
	}: {
		members: Member[];
		names: (id: string) => string;
		/** Whether several members paid, each a fixed amount (ADR 0005). */
		several: boolean;
		/** The one payer while `several` is off. */
		payerId: string;
		/** Who paid how much while `several` is on. */
		values: SplitValues;
		/** The payers as an exact split of the amount; null while it is not valid. */
		preview: SplitPreview | null;
		/** The expense's amount in minor units; null while it is not valid. */
		amount: number | null;
		currency: string;
		decimals: number;
		showErrors: boolean;
	} = $props();

	const locale = getLocale();

	/**
	 * Several payers start from the one payer, who takes the whole amount,
	 * unless the several from before are still there: switching off and on
	 * again keeps them. Back to one, the first payer stays.
	 */
	function switchMode() {
		if (several) {
			const paying = members.filter((member) => values[member.id].on);
			if (paying.length > 1 && paying.some((member) => member.id === payerId)) return;
			for (const [id, entry] of Object.entries(values)) {
				entry.on = id === payerId;
				entry.value = '';
				entry.locked = false;
			}
		} else {
			payerId = members.find((member) => values[member.id].on)?.id ?? payerId;
		}
	}

	// Open amounts split what the locked ones leave, as for an exact split.
	$effect.pre(() => {
		if (!several) return;
		const paying = members.filter((member) => values[member.id].on);
		const filled = fillOpen(
			'exact',
			amount,
			paying.map((member) => values[member.id]),
			decimals,
			locale
		);
		untrack(() => {
			paying.forEach((member, index) => {
				const entry = values[member.id];
				if (entry.value !== filled[index]) entry.value = filled[index];
			});
		});
	});

	function money(minor: number): string {
		return formatMoney(Math.abs(minor), currency, decimals, locale);
	}

	const problem = $derived.by(() => {
		if (!several || !preview || preview.ok) return null;
		switch (preview.problem) {
			case 'no_participants':
				return m.payers_none();
			case 'invalid_value':
				return showErrors
					? m.split_invalid_value({ names: preview.members.map(names).join(', ') })
					: null;
			case 'zero_value':
				return m.split_zero_value({ names: preview.members.map(names).join(', ') });
			case 'exact_sum':
				return preview.missing > 0
					? m.split_exact_open({ amount: money(preview.missing) })
					: m.split_exact_over({ amount: money(preview.missing) });
			default:
				return null;
		}
	});
</script>

<div class="flex flex-col gap-3">
	{#if several}
		<p class="font-semibold">{m.payer()}</p>
	{:else}
		<div class="flex flex-col gap-1.5">
			<label for="expense-payer" class="font-semibold">{m.payer()}</label>
			<select id="expense-payer" class="field" bind:value={payerId}>
				{#each members as member (member.id)}
					<option value={member.id}>{names(member.id)}</option>
				{/each}
			</select>
		</div>
	{/if}

	<label class="flex cursor-pointer items-center gap-3">
		<input
			type="checkbox"
			class="size-5 shrink-0 accent-accent"
			bind:checked={several}
			onchange={switchMode}
		/>
		<span>{m.payers_several()}</span>
	</label>

	{#if several}
		<p class="text-sm text-muted">{m.payers_hint()}</p>
		<ul class="divide-y divide-line border-y border-line" aria-label={m.payers_list()}>
			{#each members as member (member.id)}
				{@const entry = values[member.id]}
				<li class="flex min-h-12 items-center gap-3 py-1.5">
					<label class="flex min-w-0 flex-1 cursor-pointer items-center gap-3">
						<input
							type="checkbox"
							class="size-5 shrink-0 accent-accent"
							bind:checked={entry.on}
							onchange={() => {
								entry.locked = false;
								entry.value = '';
							}}
						/>
						<span class="truncate">{names(member.id)}</span>
					</label>
					{#if entry.on}
						<span class="flex items-center gap-1.5">
							<input
								class="field w-28 text-right tabular-nums"
								inputmode="decimal"
								autocomplete="off"
								aria-label={m.split_value_exact({ name: names(member.id) })}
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
						</span>
					{/if}
				</li>
			{/each}
		</ul>
		{#if problem}
			<p class="text-sm text-danger" aria-live="polite">{problem}</p>
		{/if}
	{/if}
</div>
