<script lang="ts">
	import { untrack } from 'svelte';

	import { ApiError } from '#lib/api/client.js';
	import type { Transfer } from '#lib/features/balances/balances.js';
	import { errorMessage } from '#lib/api/error-message.js';
	import { decimalsOf, type Currency } from '#lib/features/currencies/currencies.js';
	import { isIsoDate, today } from '#lib/features/entries/dates.js';
	import DeleteEntry from '#lib/features/entries/DeleteEntry.svelte';
	import { canChange, type PaymentEntry } from '#lib/features/entries/entries.js';
	import RateField from '#lib/features/exchange-rates/RateField.svelte';
	import {
		rateToSend,
		storedRate,
		type EcbLookup
	} from '#lib/features/exchange-rates/exchange-rates.js';
	import {
		currentMembers,
		memberLabel,
		memberName,
		type Group
	} from '#lib/features/groups/groups.js';
	import AmountFields from '#lib/features/money/AmountFields.svelte';
	import { amountInput, parseAmount, rateInput } from '#lib/features/money/money.js';
	import { NOTE_MAX } from '#lib/features/expenses/expenses.js';
	import { revealProblem } from '#lib/features/shell/reveal-problem.js';
	import { m } from '#lib/paraglide/messages.js';
	import { getLocale } from '#lib/paraglide/runtime.js';

	import { createPayment, deletePayment, updatePayment, type CreatePayment } from './payments.js';

	let {
		group,
		currencies,
		payment,
		suggestion = null,
		ondone
	}: {
		group: Group;
		currencies: Currency[];
		/** The payment to change; a new one without. */
		payment: PaymentEntry | null;
		/** For a new payment: a suggested transfer to fill in, in the base currency. */
		suggestion?: Transfer | null;
		/** After saving or deleting. */
		ondone: () => void;
	} = $props();

	const locale = getLocale();

	// The form starts from the props once; the dialog creates it anew each
	// time it opens.
	const start = untrack(() => ({ group, currencies, initial: payment, suggestion }));
	const initial = start.initial;
	const editable = initial === null || canChange(initial, start.group);

	// Members who left can still pay or be paid, to settle their balance
	// (ADR 0005).
	const members = [
		...currentMembers(start.group, locale),
		...start.group.members.filter((member) => member.removed)
	];

	const suggested = initial ? null : start.suggestion;
	let fromId = $state(initial?.fromMemberId ?? suggested?.fromMemberId ?? start.group.me);
	let toId = $state(
		initial?.toMemberId ??
			suggested?.toMemberId ??
			members.find((member) => member.id !== start.group.me)?.id ??
			''
	);
	let amountText = $state(
		initial
			? amountInput(initial.amount, decimalsOf(start.currencies, initial.currency), locale)
			: suggested
				? amountInput(
						suggested.amount,
						decimalsOf(start.currencies, start.group.baseCurrency),
						locale
					)
				: ''
	);
	let currency = $state(initial?.currency ?? start.group.baseCurrency);
	let date = $state(initial?.paidOn ?? today());
	let note = $state(initial?.note ?? '');
	const stored = initial ? storedRate(initial, initial.paidOn) : null;
	let manualRate = $state(stored?.source === 'manual');
	let rateText = $state(stored?.source === 'manual' ? rateInput(stored.rate, locale) : '');
	let ecb: EcbLookup = $state({ status: 'idle' });

	let submitted = $state(false);
	let saving = $state(false);
	let error: string | null = $state(null);

	const decimals = $derived(decimalsOf(currencies, currency));
	const amount = $derived(parseAmount(amountText, decimals, locale));
	const rate = $derived(
		rateToSend({
			from: currency,
			to: group.baseCurrency,
			date,
			manual: manualRate,
			text: rateText,
			ecb,
			stored
		})
	);
	const sameMember = $derived(submitted && (fromId === toId || !toId));
	const amountInvalid = $derived(submitted && amount === null);
	const dateInvalid = $derived(submitted && !isIsoDate(date));
	const noteInvalid = $derived([...note.trim()].length > NOTE_MAX);

	async function submit(event: SubmitEvent) {
		event.preventDefault();
		const form = event.currentTarget as HTMLFormElement;
		submitted = true;
		if (
			saving ||
			!toId ||
			fromId === toId ||
			amount === null ||
			!isIsoDate(date) ||
			noteInvalid ||
			!rate.ok
		) {
			if (!saving) void revealProblem(form);
			return;
		}
		const body: CreatePayment = {
			fromMemberId: fromId,
			toMemberId: toId,
			amount,
			currency,
			exchangeRate: rate.rate,
			paidOn: date,
			note: note.trim() || null
		};
		saving = true;
		error = null;
		try {
			if (initial) {
				await updatePayment(group.id, initial.id, initial.version, body);
			} else {
				await createPayment(group.id, body);
			}
			ondone();
		} catch (cause) {
			if (cause instanceof ApiError && cause.code === 'exchange_rate_required') {
				manualRate = true;
			}
			error = errorMessage(cause);
			void revealProblem(form);
		} finally {
			saving = false;
		}
	}

	async function remove() {
		if (!initial) return;
		await deletePayment(group.id, initial.id, initial.version);
		ondone();
	}
</script>

<form class="mt-6 flex flex-col gap-5" onsubmit={submit} novalidate>
	{#if !editable}
		<p class="rounded-lg bg-sunken px-4 py-3 text-sm">{m.payment_read_only()}</p>
	{/if}

	<fieldset class="flex flex-col gap-5" disabled={!editable}>
		<div class="grid grid-cols-1 gap-x-3 gap-y-5 sm:grid-cols-2">
			<div class="flex flex-col gap-1.5">
				<label for="payment-from" class="font-semibold">{m.payment_from()}</label>
				<select id="payment-from" class="field" bind:value={fromId}>
					{#each members as member (member.id)}
						<option value={member.id}>{memberLabel(group, member.id)}</option>
					{/each}
				</select>
			</div>
			<div class="flex flex-col gap-1.5">
				<label for="payment-to" class="font-semibold">{m.payment_to()}</label>
				<select
					id="payment-to"
					class="field"
					bind:value={toId}
					aria-invalid={sameMember}
					aria-describedby={sameMember ? 'payment-members-error' : undefined}
				>
					{#each members as member (member.id)}
						<option value={member.id}>{memberLabel(group, member.id)}</option>
					{/each}
				</select>
			</div>
			{#if sameMember}
				<p id="payment-members-error" class="text-sm text-danger sm:col-span-2">
					{m.payment_same_member()}
				</p>
			{/if}
		</div>

		<AmountFields
			idPrefix="payment"
			{currencies}
			bind:amountText
			bind:currency
			invalid={amountInvalid}
		/>

		<RateField
			idPrefix="payment"
			from={currency}
			to={group.baseCurrency}
			{date}
			{amount}
			{currencies}
			bind:manual={manualRate}
			bind:text={rateText}
			bind:ecb
			showErrors={submitted}
		/>

		<div class="flex flex-col gap-1.5">
			<label for="payment-date" class="font-semibold">{m.date()}</label>
			<input
				id="payment-date"
				type="date"
				class="field"
				bind:value={date}
				required
				aria-invalid={dateInvalid}
				aria-describedby={dateInvalid ? 'payment-date-error' : undefined}
			/>
			{#if dateInvalid}
				<p id="payment-date-error" class="text-sm text-danger">{m.date_invalid()}</p>
			{/if}
		</div>

		<div class="flex flex-col gap-1.5">
			<label for="payment-note" class="font-semibold">
				{m.note()} <span class="font-normal text-muted">({m.optional()})</span>
			</label>
			<textarea
				id="payment-note"
				class="field min-h-20 py-2"
				bind:value={note}
				maxlength={NOTE_MAX}
				aria-invalid={noteInvalid}></textarea>
		</div>
	</fieldset>

	{#if initial?.createdBy}
		<p class="text-sm text-muted">
			{m.entry_created_by({ name: memberName(group, initial.createdBy) })}
		</p>
	{/if}

	{#if error}
		<p role="alert" class="rounded-lg border border-danger/40 px-4 py-3 text-danger">{error}</p>
	{/if}

	{#if editable}
		<div class="panel-footer flex flex-col-reverse gap-2 sm:flex-row sm:items-center">
			{#if initial}
				<DeleteEntry question={m.payment_delete_confirm()} ondelete={remove} disabled={saving} />
			{/if}
			<button type="submit" class="btn-primary sm:ml-auto" disabled={saving}>{m.save()}</button>
		</div>
	{/if}
</form>
