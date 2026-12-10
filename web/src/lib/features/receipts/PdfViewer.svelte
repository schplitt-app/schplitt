<script lang="ts">
	import Download from '@lucide/svelte/icons/download';
	import X from '@lucide/svelte/icons/x';
	import { Dialog } from 'bits-ui';
	import { onDestroy, onMount } from 'svelte';
	import type { Attachment } from 'svelte/attachments';
	import { m } from '#lib/paraglide/messages.js';

	import { MAX_PAGES, drawPage, openPdf, type OpenPdf } from './pdf.js';

	let {
		open = $bindable(),
		url,
		title
	}: {
		open: boolean;
		/** Where the PDF is loaded from, and downloaded. */
		url: string;
		title: string;
	} = $props();

	let pages: number[] = $state([]);
	let more = $state(false);
	let failed = $state(false);
	let loading = $state(true);
	let opened: OpenPdf | null = null;
	let gone = false;

	// The list mounts a viewer per receipt, so it loads once.
	onMount(() => {
		openPdf(url)
			.then((pdf) => {
				if (gone) {
					void pdf.close();
					return;
				}
				opened = pdf;
				const total = pdf.document.numPages;
				more = total > MAX_PAGES;
				pages = Array.from({ length: Math.min(total, MAX_PAGES) }, (_, index) => index + 1);
			})
			.catch(() => (failed = true))
			.finally(() => (loading = false));
	});

	onDestroy(() => {
		gone = true;
		void opened?.close();
	});

	/** Draws the page into its canvas once the canvas is there. */
	function page(number: number): Attachment<HTMLCanvasElement> {
		return (canvas) => {
			if (!opened) return;
			drawPage(opened.document, number, canvas, canvas.clientWidth || 600).catch(
				() => (failed = true)
			);
		};
	}
</script>

<Dialog.Root bind:open>
	<Dialog.Portal>
		<Dialog.Overlay class="fixed inset-0 z-50 bg-black/60" />
		<Dialog.Content
			class="fixed inset-2 z-50 flex flex-col rounded-2xl border border-line bg-surface shadow-xl sm:inset-8"
		>
			<div class="flex items-center gap-2 border-b border-line p-3">
				<Dialog.Title level={2} class="min-w-0 flex-1 truncate font-semibold">{title}</Dialog.Title>
				<!-- The server sends the file; the app's router stays out. -->
				<!-- eslint-disable svelte/no-navigation-without-resolve -->
				<a
					href={url}
					download=""
					data-sveltekit-reload
					class="btn-quiet size-11 px-0"
					aria-label={m.receipt_download()}
				>
					<Download class="size-5" aria-hidden="true" />
				</a>
				<Dialog.Close class="btn-quiet size-11 px-0" aria-label={m.close()}>
					<X class="size-5" aria-hidden="true" />
				</Dialog.Close>
			</div>
			<div class="flex-1 overflow-auto bg-sunken p-3" aria-busy={loading}>
				{#if failed}
					<p role="alert" class="text-danger">{m.receipt_pdf_failed()}</p>
				{:else if loading}
					<p class="text-muted">{m.loading()}</p>
				{/if}
				<div class="mx-auto flex max-w-3xl flex-col gap-3">
					{#each pages as number (number)}
						<canvas
							{@attach page(number)}
							class="w-full bg-white shadow"
							aria-label={m.receipt_pdf_page({ number, count: pages.length })}
						></canvas>
					{/each}
					{#if more}
						<p class="text-sm text-muted">{m.receipt_pdf_more({ count: MAX_PAGES })}</p>
					{/if}
				</div>
			</div>
		</Dialog.Content>
	</Dialog.Portal>
</Dialog.Root>
