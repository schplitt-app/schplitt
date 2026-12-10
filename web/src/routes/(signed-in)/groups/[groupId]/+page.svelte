<script lang="ts">
	import { goto, invalidate } from '$app/navigation';
	import { resolve } from '$app/paths';
	import { navigating } from '$app/state';
	import Plus from '@lucide/svelte/icons/plus';
	import { ToggleGroup } from 'bits-ui';
	import { MediaQuery } from 'svelte/reactivity';

	import { errorMessage } from '#lib/api/error-message.js';
	import type { Transfer } from '#lib/features/balances/balances.js';
	import BalancesPanel from '#lib/features/balances/BalancesPanel.svelte';
	import MyBalance from '#lib/features/balances/MyBalance.svelte';
	import {
		appendPage,
		filterToParams,
		isFiltered,
		listEntries,
		type Entry,
		type EntryFilter
	} from '#lib/features/entries/entries.js';
	import { WIDEST_QUERY } from '#lib/features/groups/last-group.js';
	import FormDialog from '#lib/features/shell/FormDialog.svelte';
	import SidePanel from '#lib/features/shell/SidePanel.svelte';
	import EntryFilters from '#lib/features/entries/EntryFilters.svelte';
	import EntryList from '#lib/features/entries/EntryList.svelte';
	import ExpenseForm from '#lib/features/expenses/ExpenseForm.svelte';
	import PaymentForm from '#lib/features/payments/PaymentForm.svelte';
	import { m } from '#lib/paraglide/messages.js';

	import type { PageProps } from './$types';

	let { data }: PageProps = $props();

	// The first page comes from the load function; older pages add to it
	// until the filters change.
	let loaded = $derived(
		data.entries ? { entries: data.entries.entries, next: data.entries.nextCursor } : null
	);
	let loadingMore = $state(false);
	let moreError: string | null = $state(null);

	/** What the form shows: a new or an existing expense or payment. */
	let editing: {
		kind: 'expense' | 'payment';
		entry: Entry | null;
		/** For a new payment: a suggested transfer recorded as paid. */
		suggestion?: Transfer | null;
	} = $state({
		kind: 'expense',
		entry: null
	});

	let editorOpen = $state(false);

	// From 1280 px the form opens in a third column next to the list,
	// which shows the balances while no form is open; below, in a dialog.
	const wide = new MediaQuery(WIDEST_QUERY);

	const editorTitle = $derived(
		editing.kind === 'expense'
			? editing.entry
				? m.expense_edit_title()
				: m.expense_create_title()
			: editing.entry
				? m.payment_edit_title()
				: m.payment_create_title()
	);
	const editorDescription = $derived(
		editing.kind === 'payment' && !editing.entry
			? editing.suggestion
				? m.transfer_record_description()
				: m.payment_description()
			: undefined
	);

	const filtering = $derived(navigating.to?.route.id === '/(signed-in)/groups/[groupId]');

	function changeFilter(filter: EntryFilter) {
		if (!data.group) return;
		const params = filterToParams(filter);
		const groupId = data.group.id;
		const target =
			params.size > 0
				? resolve(`/(signed-in)/groups/[groupId]?${params}`, { groupId })
				: resolve('/(signed-in)/groups/[groupId]', { groupId });
		// Keeps focus and scroll, so typing in the search field goes on.
		goto(target, { replace: true, reset: false });
	}

	async function loadMore() {
		const shown = loaded;
		if (!data.group || !shown?.next) return;
		loadingMore = true;
		moreError = null;
		try {
			const page = await listEntries(data.group.id, data.filter, shown.next);
			// Filters changed meanwhile: the page belongs to the old list.
			if (loaded !== shown) return;
			loaded = { entries: appendPage(shown.entries, page.entries), next: page.nextCursor };
		} catch (cause) {
			moreError = errorMessage(cause);
		} finally {
			loadingMore = false;
		}
	}

	function open(kind: 'expense' | 'payment', entry: Entry | null) {
		editing = { kind, entry };
		editorOpen = true;
	}

	function record(transfer: Transfer) {
		editing = { kind: 'payment', entry: null, suggestion: transfer };
		editorOpen = true;
	}

	async function refresh() {
		await Promise.all([invalidate('app:entries'), invalidate('app:balances')]);
	}

	/**
	 * Closes the form. Receipts upload and delete on their own, so the list
	 * loads again for their count.
	 */
	function close() {
		editorOpen = false;
		void invalidate('app:entries');
	}

	async function done() {
		editorOpen = false;
		await refresh();
	}
</script>

<svelte:head>
	{#if data.group}
		<title>{data.group.name} – {m.app_name()}</title>
	{/if}
</svelte:head>

{#if data.group && loaded && data.balances}
	{@const group = data.group}

	<div class="xl:grid xl:grid-cols-[minmax(0,1fr)_minmax(22rem,28rem)] xl:gap-10">
		<div class="min-w-0">
			{#if !wide.current}
				<div class="mt-8">
					<MyBalance {group} balances={data.balances} currencies={data.currencies} />
				</div>
			{/if}

			<section class="mt-10 xl:mt-8" aria-labelledby="entries-title">
				<div class="flex flex-wrap items-center justify-between gap-3">
					<h2 id="entries-title" class="text-xl font-bold">{m.entries_title()}</h2>
					<!-- One button: an expense is one tap away, a payment one more. -->
					<button
						type="button"
						class="btn-primary"
						aria-label={m.entry_add_label()}
						onclick={() => open('expense', null)}
					>
						<Plus class="size-5" aria-hidden="true" />
						{m.entry_add()}
					</button>
				</div>

				<div class="mt-4">
					{#key group.id}
						<EntryFilters
							filter={data.filter}
							{group}
							categories={data.categories}
							onchange={changeFilter}
						/>
					{/key}
				</div>

				<div class={['mt-6 transition-opacity', filtering && 'opacity-60']} aria-busy={filtering}>
					{#if loaded.entries.length === 0}
						<p class="max-w-prose text-lg text-muted">
							{isFiltered(data.filter) ? m.entries_none_match() : m.entries_empty()}
						</p>
					{:else}
						<EntryList
							{group}
							categories={data.categories}
							currencies={data.currencies}
							entries={loaded.entries}
							selected={wide.current && editorOpen ? editing.entry?.id : null}
							onopen={(entry) => open(entry.type, entry)}
						/>
					{/if}

					{#if moreError}
						<p role="alert" class="mt-4 text-danger">{moreError}</p>
					{/if}
					{#if loaded.next}
						<button
							type="button"
							class="btn-quiet mt-4 w-full border border-line"
							disabled={loadingMore}
							onclick={loadMore}
						>
							{loadingMore ? m.loading() : m.entries_load_more()}
						</button>
					{/if}
				</div>
			</section>
		</div>

		{#if wide.current}
			<aside
				class="sticky top-0 max-h-dvh self-start overflow-y-auto pt-8 pb-8"
				aria-label={editorOpen ? undefined : m.balances_title()}
			>
				{#if editorOpen}
					{#key editing}
						<SidePanel title={editorTitle} description={editorDescription} onclose={close}>
							{@render editor()}
						</SidePanel>
					{/key}
				{:else}
					<!-- A card like the form that opens in its place, so the
					balances read apart from the entries. -->
					<div class="rounded-2xl border border-line bg-surface p-6">
						<MyBalance {group} balances={data.balances} currencies={data.currencies} link={false} />
						<div class="mt-6 border-t border-line pt-6">
							<BalancesPanel
								{group}
								balances={data.balances}
								currencies={data.currencies}
								reminders={data.reminders}
								onrecord={record}
								card
							/>
						</div>
					</div>
				{/if}
			</aside>
		{/if}
	</div>

	{#snippet editor()}
		{#if !editing.entry && !editing.suggestion}
			<ToggleGroup.Root
				type="single"
				bind:value={
					() => editing.kind,
					(kind) => {
						// Tapping the chosen side again keeps it chosen.
						if (kind === 'expense' || kind === 'payment') editing = { kind, entry: null };
						else editing = { ...editing };
					}
				}
				aria-label={m.entry_kind()}
				class="mb-5 grid grid-cols-2 gap-1 rounded-xl border border-line bg-sunken p-1"
			>
				{#each [['expense', m.expense_add()], ['payment', m.payment_add()]] as [kind, label] (kind)}
					<ToggleGroup.Item
						value={kind}
						class="min-h-11 rounded-lg px-3 font-semibold text-muted data-[state=on]:bg-surface data-[state=on]:text-ink data-[state=on]:shadow-sm"
					>
						{label}
					</ToggleGroup.Item>
				{/each}
			</ToggleGroup.Root>
		{/if}
		{#if editing.kind === 'expense'}
			<ExpenseForm
				{group}
				categories={data.categories}
				currencies={data.currencies}
				expense={editing.entry?.type === 'expense' ? editing.entry : null}
				onsaved={refresh}
				ondone={done}
			/>
		{:else}
			<PaymentForm
				{group}
				currencies={data.currencies}
				payment={editing.entry?.type === 'payment' ? editing.entry : null}
				suggestion={editing.suggestion ?? null}
				ondone={done}
			/>
		{/if}
	{/snippet}

	<FormDialog
		bind:open={() => editorOpen && !wide.current, (open) => (open ? (editorOpen = true) : close())}
		title={editorTitle}
		description={editorDescription}
	>
		{@render editor()}
	</FormDialog>
{/if}
