<script lang="ts">
	import { untrack } from 'svelte';

	import { ApiError } from '#lib/api/client.js';
	import { errorMessage } from '#lib/api/error-message.js';
	import { categoryName, type Category } from '#lib/features/categories/categories.js';
	import { decimalsOf, type Currency } from '#lib/features/currencies/currencies.js';
	import { isIsoDate, today } from '#lib/features/entries/dates.js';
	import DeleteEntry from '#lib/features/entries/DeleteEntry.svelte';
	import { canChange, type ExpenseEntry } from '#lib/features/entries/entries.js';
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
		type Group,
		type Member
	} from '#lib/features/groups/groups.js';
	import AmountFields from '#lib/features/money/AmountFields.svelte';
	import { amountInput, parseAmount, rateInput } from '#lib/features/money/money.js';
	import ReceiptList from '#lib/features/receipts/ReceiptList.svelte';
	import { revealProblem } from '#lib/features/shell/reveal-problem.js';
	import { m } from '#lib/paraglide/messages.js';
	import { getLocale } from '#lib/paraglide/runtime.js';

	import {
		NOTE_MAX,
		createExpense,
		deleteExpense,
		isValidTitle,
		updateExpense,
		type CreateExpense
	} from './expenses.js';
	import PayerEditor from './PayerEditor.svelte';
	import { previewSplit, type SplitMethod, type SplitValues } from './split.js';
	import SplitEditor from './SplitEditor.svelte';

	let {
		group,
		categories,
		currencies,
		expense,
		onsaved,
		ondone
	}: {
		group: Group;
		categories: Category[];
		currencies: Currency[];
		/** The expense to change; a new one without. */
		expense: ExpenseEntry | null;
		/**
		 * After the expense is saved but a receipt is not: the dialog stays
		 * open, so the user can try again.
		 */
		onsaved: () => void;
		/** After saving the expense with its receipts, or deleting it. */
		ondone: () => void;
	} = $props();

	const locale = getLocale();

	// The form starts from the props once; the dialog creates it anew each
	// time it opens.
	const start = untrack(() => ({ group, currencies, initial: expense }));
	const initial = start.initial;
	const editable = initial === null || canChange(initial, start.group);

	/**
	 * Current members, and members who left but are in the expense already:
	 * an edited expense may keep them (ADR 0005).
	 */
	const members: Member[] = [
		...currentMembers(start.group, locale),
		...start.group.members.filter(
			(member) =>
				member.removed &&
				initial !== null &&
				(initial.payers.some((payer) => payer.memberId === member.id) ||
					initial.shares.some((share) => share.memberId === member.id))
		)
	];

	function startValue(method: SplitMethod, value: number | null | undefined): string {
		if (value == null) return '';
		switch (method) {
			case 'shares':
				return String(value);
			case 'percent':
				return amountInput(value, 2, locale);
			default:
				return amountInput(value, decimalsOf(start.currencies, initial?.currency ?? ''), locale);
		}
	}

	let title = $state(initial?.title ?? '');
	let amountText = $state(
		initial
			? amountInput(initial.amount, decimalsOf(start.currencies, initial.currency), locale)
			: ''
	);
	let currency = $state(initial?.currency ?? start.group.baseCurrency);
	let date = $state(initial?.spentOn ?? today());
	let categoryId = $state(initial?.categoryId ?? '');
	let several = $state((initial?.payers.length ?? 0) > 1);
	let payerId = $state(initial?.payers.length === 1 ? initial.payers[0].memberId : start.group.me);
	let payerValues: SplitValues = $state(
		Object.fromEntries(
			members.map((member) => {
				const paid = initial?.payers.find((payer) => payer.memberId === member.id);
				return [
					member.id,
					// Locked like the split, so a new amount does not replace them.
					{
						on: paid !== undefined,
						value: paid ? startValue('exact', paid.amount) : '',
						locked: paid !== undefined
					}
				];
			})
		)
	);
	let method: SplitMethod = $state(initial?.splitMethod ?? 'equal');
	let values: SplitValues = $state(
		Object.fromEntries(
			members.map((member) => {
				if (!initial) return [member.id, { on: !member.removed, value: '', locked: false }];
				const share = initial.shares.find((candidate) => candidate.memberId === member.id);
				return [
					member.id,
					// Locked, so a new amount does not replace the stored split.
					{
						on: share !== undefined,
						value: startValue(initial.splitMethod, share?.value),
						locked: share !== undefined
					}
				];
			})
		)
	);
	let note = $state(initial?.note ?? '');
	const stored = initial ? storedRate(initial, initial.spentOn) : null;
	let manualRate = $state(stored?.source === 'manual');
	let rateText = $state(stored?.source === 'manual' ? rateInput(stored.rate, locale) : '');
	let ecb: EcbLookup = $state({ status: 'idle' });

	/**
	 * The expense as stored; a new one has none until it is created.
	 * `body` is what this dialog last saved, so saving again only to retry
	 * receipts does not write the same expense once more.
	 */
	let saved: { id: string; version: number; title: string; body: string | null } | null = $state(
		initial ? { id: initial.id, version: initial.version, title: initial.title, body: null } : null
	);
	let receipts: ReceiptList | undefined = $state();

	let submitted = $state(false);
	let saving = $state(false);
	let error: string | null = $state(null);

	const decimals = $derived(decimalsOf(currencies, currency));
	const amount = $derived(parseAmount(amountText, decimals, locale));
	const participants = $derived(
		members
			.filter((member) => values[member.id].on)
			.map((member) => ({ member: member.id, value: values[member.id].value }))
	);
	const preview = $derived(
		amount !== null
			? previewSplit(method, amount, participants, decimals, locale)
			: participants.length === 0
				? previewSplit(method, 1, participants, decimals, locale)
				: null
	);
	/** Several payers are checked like an exact split of the amount. */
	const payerPreview = $derived(
		several && amount !== null
			? previewSplit(
					'exact',
					amount,
					members
						.filter((member) => payerValues[member.id].on)
						.map((member) => ({ member: member.id, value: payerValues[member.id].value })),
					decimals,
					locale
				)
			: null
	);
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
	const titleInvalid = $derived(submitted && !isValidTitle(title));
	const amountInvalid = $derived(submitted && amount === null);
	const dateInvalid = $derived(submitted && !isIsoDate(date));
	const noteInvalid = $derived([...note.trim()].length > NOTE_MAX);

	async function submit(event: SubmitEvent) {
		event.preventDefault();
		const form = event.currentTarget as HTMLFormElement;
		submitted = true;
		if (
			saving ||
			!isValidTitle(title) ||
			amount === null ||
			!isIsoDate(date) ||
			noteInvalid ||
			!preview?.ok ||
			(several && !payerPreview?.ok) ||
			!rate.ok
		) {
			if (!saving) void revealProblem(form);
			return;
		}
		const payers =
			several && payerPreview?.ok
				? [...payerPreview.shares].map(([memberId, paid]) => ({ memberId, amount: paid }))
				: [{ memberId: payerId, amount }];
		const body: CreateExpense = {
			title: title.trim(),
			categoryId: categoryId || null,
			spentOn: date,
			amount,
			currency,
			exchangeRate: rate.rate,
			payers,
			splitMethod: method,
			shares: preview.request,
			note: note.trim() || null
		};
		saving = true;
		error = null;
		try {
			const sent = JSON.stringify(body);
			if (saved?.body !== sent) {
				const stored = saved
					? await updateExpense(group.id, saved.id, saved.version, body)
					: await createExpense(group.id, body);
				saved = { id: stored.id, version: stored.version, title: stored.title, body: sent };
			}
			if (receipts && !(await receipts.uploadPending(saved.id))) {
				error = m.receipts_upload_failed();
				onsaved();
				return;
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
		if (!saved) return;
		await deleteExpense(group.id, saved.id, saved.version);
		ondone();
	}
</script>

<form class="mt-6 flex flex-col gap-5" onsubmit={submit} novalidate>
	{#if !editable}
		<p class="rounded-lg bg-sunken px-4 py-3 text-sm">{m.expense_read_only()}</p>
	{/if}

	<fieldset class="flex flex-col gap-5" disabled={!editable}>
		<div class="flex flex-col gap-1.5">
			<label for="expense-title" class="font-semibold">{m.expense_title()}</label>
			<input
				id="expense-title"
				class="field"
				bind:value={title}
				placeholder={m.expense_title_placeholder()}
				autocomplete="off"
				required
				aria-invalid={titleInvalid}
				aria-describedby={titleInvalid ? 'expense-title-error' : undefined}
			/>
			{#if titleInvalid}
				<p id="expense-title-error" class="text-sm text-danger">{m.expense_title_invalid()}</p>
			{/if}
		</div>

		<AmountFields
			idPrefix="expense"
			{currencies}
			bind:amountText
			bind:currency
			invalid={amountInvalid}
		/>

		<RateField
			idPrefix="expense"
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

		<div class="grid grid-cols-1 gap-x-3 gap-y-5 sm:grid-cols-2">
			<div class="flex flex-col gap-1.5">
				<label for="expense-date" class="font-semibold">{m.date()}</label>
				<input
					id="expense-date"
					type="date"
					class="field"
					bind:value={date}
					required
					aria-invalid={dateInvalid}
					aria-describedby={dateInvalid ? 'expense-date-error' : undefined}
				/>
				{#if dateInvalid}
					<p id="expense-date-error" class="text-sm text-danger">{m.date_invalid()}</p>
				{/if}
			</div>
			<div class="flex flex-col gap-1.5">
				<label for="expense-category" class="font-semibold">{m.category()}</label>
				<select id="expense-category" class="field" bind:value={categoryId}>
					<option value="">{m.category_none()}</option>
					{#each categories as category (category.id)}
						<option value={category.id}>{categoryName(category)}</option>
					{/each}
				</select>
			</div>
		</div>

		<PayerEditor
			{members}
			names={(id) => memberLabel(group, id)}
			bind:several
			bind:payerId
			bind:values={payerValues}
			preview={payerPreview}
			{amount}
			{currency}
			{decimals}
			showErrors={submitted}
		/>

		<SplitEditor
			{members}
			names={(id) => memberLabel(group, id)}
			bind:method
			bind:values
			{preview}
			{amount}
			{currency}
			{decimals}
			showErrors={submitted}
		/>

		<div class="flex flex-col gap-1.5">
			<label for="expense-note" class="font-semibold">
				{m.note()} <span class="font-normal text-muted">({m.optional()})</span>
			</label>
			<textarea
				id="expense-note"
				class="field min-h-20 py-2"
				bind:value={note}
				maxlength={NOTE_MAX}
				aria-invalid={noteInvalid}></textarea>
		</div>
	</fieldset>

	<ReceiptList bind:this={receipts} groupId={group.id} expenseId={saved?.id ?? null} {editable} />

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
			{#if saved}
				<DeleteEntry
					question={m.expense_delete_confirm({ title: saved.title })}
					ondelete={remove}
					disabled={saving}
				/>
			{/if}
			<button type="submit" class="btn-primary sm:ml-auto" disabled={saving}>{m.save()}</button>
		</div>
	{/if}
</form>
