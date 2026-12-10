<script lang="ts">
	import FileText from '@lucide/svelte/icons/file-text';
	import ImageIcon from '@lucide/svelte/icons/image';
	import Paperclip from '@lucide/svelte/icons/paperclip';
	import RotateCw from '@lucide/svelte/icons/rotate-cw';
	import X from '@lucide/svelte/icons/x';
	import { onDestroy, onMount, untrack } from 'svelte';

	import { errorMessage } from '#lib/api/error-message.js';
	import ConfirmDialog from '#lib/features/shell/ConfirmDialog.svelte';
	import { m } from '#lib/paraglide/messages.js';
	import { getLocale } from '#lib/paraglide/runtime.js';

	import PdfViewer from './PdfViewer.svelte';
	import {
		DEFAULT_LIMITS,
		RECEIPT_ACCEPT,
		deleteReceipt,
		fileKind,
		formatSize,
		isShownInline,
		listReceipts,
		prepareFile,
		receiptLimits,
		receiptUrl,
		refusedForGood,
		thumbnailUrl,
		uploadReceipt,
		uuidv7,
		type Receipt
	} from './receipts.js';

	let {
		groupId,
		expenseId,
		editable
	}: {
		groupId: string;
		/** The saved expense; until then, picked files wait for {@link uploadPending}. */
		expenseId: string | null;
		/** Whether the user may add and delete receipts (ADR 0006). */
		editable: boolean;
	} = $props();

	/** A receipt shown in the list: stored, or a picked file on its way. */
	interface Item {
		/** The receipt's ID, chosen before uploading. */
		id: string;
		/**
		 * `failed` may work when sent again; `refused` never will, and does
		 * not count towards the limit.
		 */
		status: 'stored' | 'preparing' | 'waiting' | 'uploading' | 'failed' | 'refused';
		receipt: Receipt | null;
		/** The picked file's name; stored receipts have none. */
		name: string | null;
		pdf: boolean;
		/** The prepared file, until it is stored. */
		file: Blob | null;
		/** A local URL of the photo, shown instead of loading it again. */
		preview: string | null;
		error: string | null;
	}

	const locale = getLocale();

	let items: Item[] = $state([]);
	/** Whether the stored receipts are listed; a new expense has none. */
	let loaded = $state(untrack(() => expenseId === null));
	let loading = $state(false);
	let loadError: string | null = $state(null);
	let limitHit = $state(false);
	let picker: HTMLInputElement | undefined = $state();
	let deleting: Item | null = $state(null);
	let confirmOpen = $state(false);
	/** What the server takes; its defaults until it has said. */
	let limits = $state(DEFAULT_LIMITS);
	/**
	 * Pictures that did not load: `thumbnail` if the server has no
	 * thumbnail, so the file is shown; `file` if that did not load either.
	 */
	let broken: Record<string, 'thumbnail' | 'file'> = $state({});
	let viewing: Item | null = $state(null);
	let viewerOpen = $state(false);

	// Bookkeeping only: nothing is drawn from these, so they need not be
	// reactive.
	/** Files still being made ready, so an upload can wait for them. */
	// eslint-disable-next-line svelte/prefer-svelte-reactivity
	const preparing = new Map<string, Promise<void>>();
	/** Uploads under way, so saving can wait for them. */
	// eslint-disable-next-line svelte/prefer-svelte-reactivity
	const uploading = new Map<string, Promise<void>>();
	/**
	 * Photos are redrawn one after another: decoding several large photos
	 * at once could take more memory than a phone gives the tab.
	 */
	let queue: Promise<void> = Promise.resolve();

	const room = $derived(
		limits.maxPerExpense - items.filter((item) => item.status !== 'refused').length
	);

	onMount(() => {
		void receiptLimits().then((asked) => (limits = asked));
		if (expenseId) void load(expenseId);
	});

	onDestroy(() => {
		for (const item of items) {
			if (item.preview) URL.revokeObjectURL(item.preview);
		}
	});

	async function load(id: string) {
		loading = true;
		loadError = null;
		try {
			const stored = await listReceipts(groupId, id);
			// Receipts uploaded meanwhile are in both lists.
			const shown = new Set(items.map((item) => item.id));
			items = [...stored.filter((receipt) => !shown.has(receipt.id)).map(storedItem), ...items];
			loaded = true;
		} catch (cause) {
			loadError = errorMessage(cause);
		} finally {
			loading = false;
		}
	}

	function storedItem(receipt: Receipt): Item {
		return {
			id: receipt.id,
			status: 'stored',
			receipt,
			name: null,
			pdf: receipt.mediaType === 'application/pdf',
			file: null,
			preview: null,
			error: null
		};
	}

	/** The item as it is in the list now; state proxies stay current. */
	function find(id: string): Item | undefined {
		return items.find((item) => item.id === id);
	}

	function pick(event: Event & { currentTarget: HTMLInputElement }) {
		const files = [...(event.currentTarget.files ?? [])];
		event.currentTarget.value = '';
		limitHit = files.length > room;
		for (const file of files.slice(0, Math.max(0, room))) {
			const id = uuidv7();
			items.push({
				id,
				status: 'preparing',
				receipt: null,
				name: file.name,
				pdf: fileKind(file) === 'pdf',
				file: null,
				preview: null,
				error: null
			});
			const ready = queue.then(() => prepare(id, file)).finally(() => preparing.delete(id));
			queue = ready;
			preparing.set(id, ready);
		}
	}

	async function prepare(id: string, file: File) {
		// Removed while it waited for its turn.
		if (!find(id)) return;
		const prepared = await prepareFile(file, limits.maxBytes);
		const item = find(id);
		if (!item) return;
		if (!prepared.ok) {
			item.status = 'refused';
			item.error =
				prepared.problem === 'receipt_too_large'
					? m.receipt_too_large({ size: formatSize(limits.maxBytes, locale) })
					: m.error_not_a_receipt();
			return;
		}
		item.file = prepared.file;
		if (prepared.file.type === 'image/jpeg') {
			item.preview = URL.createObjectURL(prepared.file);
		}
		item.status = 'waiting';
		if (expenseId) void upload(id, expenseId);
	}

	function upload(id: string, toExpense: string): Promise<void> {
		const running = uploading.get(id);
		if (running) return running;
		const done = send(id, toExpense).finally(() => uploading.delete(id));
		uploading.set(id, done);
		return done;
	}

	async function send(id: string, toExpense: string) {
		const item = find(id);
		if (!item?.file) return;
		item.status = 'uploading';
		item.error = null;
		try {
			const receipt = await uploadReceipt(groupId, toExpense, id, item.file);
			const current = find(id);
			if (!current) return;
			current.receipt = receipt;
			current.file = null;
			current.status = 'stored';
		} catch (cause) {
			const current = find(id);
			if (!current) return;
			current.status = refusedForGood(cause) ? 'refused' : 'failed';
			current.error = errorMessage(cause);
		}
	}

	/**
	 * Uploads every picked file that is not stored yet, once the expense is
	 * saved, including files picked meanwhile. Whether all of them are
	 * stored now; files the server refused for good do not count.
	 */
	export async function uploadPending(toExpense: string): Promise<boolean> {
		do {
			await Promise.all(preparing.values());
			for (const item of items) {
				if (item.status === 'waiting' || item.status === 'failed') void upload(item.id, toExpense);
			}
			await Promise.all(uploading.values());
		} while (preparing.size > 0 || uploading.size > 0);
		return items.every((item) => item.status === 'stored' || item.status === 'refused');
	}

	function remove(item: Item) {
		if (item.status === 'stored') {
			deleting = item;
			confirmOpen = true;
			return;
		}
		discard(item.id);
	}

	function discard(id: string) {
		const item = find(id);
		if (item?.preview) URL.revokeObjectURL(item.preview);
		items = items.filter((candidate) => candidate.id !== id);
		limitHit = false;
	}

	async function confirmDelete() {
		const receipt = deleting?.receipt;
		if (!receipt || !expenseId) return;
		await deleteReceipt(groupId, expenseId, receipt);
		discard(receipt.id);
	}

	function label(item: Item): string {
		const name = item.name ?? (item.pdf ? m.receipt_pdf() : m.receipt_photo());
		const size = item.receipt?.size ?? item.file?.size;
		return size === undefined ? name : `${name} · ${formatSize(size, locale)}`;
	}

	function statusText(item: Item): string | null {
		switch (item.status) {
			case 'preparing':
				return m.receipt_preparing();
			case 'waiting':
				return m.receipt_waiting();
			case 'uploading':
				return m.receipt_uploading();
			case 'failed':
			case 'refused':
				return item.error;
			default:
				return null;
		}
	}

	function failed(item: Item): boolean {
		return item.status === 'failed' || item.status === 'refused';
	}

	function href(item: Item): string | null {
		return expenseId && item.receipt ? receiptUrl(groupId, expenseId, item.receipt.id) : null;
	}

	/**
	 * What the tile shows: the local photo, else the server's thumbnail,
	 * else a JPEG or PNG file itself, else nothing and an icon. HEIC files
	 * are not tried: most browsers cannot draw them.
	 */
	function thumbnail(item: Item): string | null {
		if (item.preview) return item.preview;
		if (!expenseId || !item.receipt || item.pdf) return null;
		switch (broken[item.id]) {
			case undefined:
				return thumbnailUrl(groupId, expenseId, item.receipt.id);
			case 'thumbnail':
				return isShownInline(item.receipt) ? href(item) : null;
			default:
				return null;
		}
	}

	function pictureFailed(item: Item) {
		broken[item.id] = broken[item.id] === undefined ? 'thumbnail' : 'file';
	}

	function view(item: Item) {
		viewing = item;
		viewerOpen = true;
	}
</script>

{#if editable || items.length > 0 || loadError}
	<section class="flex flex-col gap-2" aria-labelledby="receipts-title" aria-busy={loading}>
		<div class="flex flex-wrap items-center justify-between gap-2">
			<h3 id="receipts-title" class="font-semibold">
				{m.receipts_title()}
				{#if editable}<span class="font-normal text-muted">({m.optional()})</span>{/if}
			</h3>
			{#if editable && loaded && room > 0}
				<button type="button" class="btn-quiet border border-line" onclick={() => picker?.click()}>
					<Paperclip class="size-5" aria-hidden="true" />
					{m.receipt_add()}
				</button>
				<input
					bind:this={picker}
					type="file"
					class="hidden"
					accept={RECEIPT_ACCEPT}
					multiple
					aria-label={m.receipt_add()}
					onchange={pick}
				/>
			{/if}
		</div>

		{#if editable}
			<p class="text-sm text-muted">
				{m.receipts_hint({ size: formatSize(limits.maxBytes, locale) })}
			</p>
		{/if}

		{#if loadError}
			<p role="alert" class="text-danger">
				{loadError}
				<button type="button" class="ml-1 underline" onclick={() => expenseId && load(expenseId)}>
					{m.try_again()}
				</button>
			</p>
		{:else if loading}
			<p class="text-muted">{m.loading()}</p>
		{/if}

		{#if limitHit}
			<p role="status" class="text-sm text-danger">
				{m.receipts_limit({ count: limits.maxPerExpense })}
			</p>
		{/if}

		{#if items.length > 0}
			<ul class="flex flex-col gap-2" aria-label={m.receipts_title()}>
				{#each items as item (item.id)}
					{@const link = href(item)}
					{@const image = thumbnail(item)}
					{@const status = statusText(item)}
					<li
						class={[
							'flex items-center gap-3 rounded-lg border p-2',
							failed(item) ? 'border-danger/40' : 'border-line'
						]}
					>
						<div
							class="flex size-14 shrink-0 items-center justify-center overflow-hidden rounded-md bg-sunken text-muted"
						>
							{#if image}
								<img
									src={image}
									alt=""
									class="size-full object-cover"
									onerror={() => item.preview || pictureFailed(item)}
								/>
							{:else if item.pdf}
								<FileText class="size-6" aria-hidden="true" />
							{:else}
								<ImageIcon class="size-6" aria-hidden="true" />
							{/if}
						</div>
						<div class="flex min-w-0 flex-1 flex-col">
							{#if link && item.pdf}
								<button
									type="button"
									class="truncate text-left font-medium underline-offset-2 hover:underline"
									onclick={() => view(item)}
								>
									{label(item)}
								</button>
							{:else if link}
								<!-- The server sends the file; the app's router stays out. -->
								<!-- eslint-disable svelte/no-navigation-without-resolve -->
								<a
									href={link}
									data-sveltekit-reload
									class="truncate font-medium underline-offset-2 hover:underline"
									target={item.receipt && isShownInline(item.receipt) ? '_blank' : undefined}
									rel="noopener"
									download={item.receipt && isShownInline(item.receipt) ? undefined : ''}
								>
									{label(item)}
								</a>
							{:else}
								<span class="truncate font-medium">{label(item)}</span>
							{/if}
							{#if status}
								<span
									class={['text-sm', failed(item) ? 'text-danger' : 'text-muted']}
									role={failed(item) ? 'alert' : undefined}
								>
									{status}
								</span>
							{/if}
						</div>
						{#if editable}
							{#if item.status === 'failed' && expenseId}
								<button
									type="button"
									class="btn-quiet size-11 px-0"
									aria-label={m.receipt_retry()}
									onclick={() => expenseId && upload(item.id, expenseId)}
								>
									<RotateCw class="size-5" aria-hidden="true" />
								</button>
							{/if}
							{#if item.status !== 'uploading' && item.status !== 'preparing'}
								<button
									type="button"
									class="btn-quiet size-11 px-0"
									aria-label={item.status === 'stored'
										? m.receipt_delete({ name: label(item) })
										: m.receipt_remove({ name: label(item) })}
									onclick={() => remove(item)}
								>
									<X class="size-5" aria-hidden="true" />
								</button>
							{/if}
						{/if}
					</li>
				{/each}
			</ul>
		{/if}
	</section>
{/if}

<ConfirmDialog
	bind:open={confirmOpen}
	title={m.delete_confirm_title()}
	question={m.receipt_delete_confirm()}
	confirmLabel={m.delete()}
	onconfirm={confirmDelete}
/>

{#if viewing && expenseId && viewing.receipt}
	{#key viewing.id}
		<PdfViewer
			bind:open={viewerOpen}
			url={receiptUrl(groupId, expenseId, viewing.receipt.id)}
			title={label(viewing)}
		/>
	{/key}
{/if}
