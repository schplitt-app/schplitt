<script lang="ts">
	import { Dialog } from 'bits-ui';
	import X from '@lucide/svelte/icons/x';
	import type { Snippet } from 'svelte';

	import { m } from '#lib/paraglide/messages.js';

	let {
		open = $bindable(),
		title,
		description,
		children
	}: {
		open: boolean;
		title: string;
		description?: string;
		/** Created each time the dialog opens, so forms start afresh. */
		children: Snippet;
	} = $props();
</script>

<Dialog.Root bind:open>
	<Dialog.Portal>
		<Dialog.Overlay class="fixed inset-0 z-50 bg-black/40" />
		<!-- The title stays at the top while the form scrolls below it; a
		form keeps its buttons in view with the panel-footer utility. From
		1024 px it is centred over the content, right of the 18rem column of
		groups (signed-in layout), not over the whole window. -->
		<Dialog.Content
			class="fixed inset-x-0 bottom-0 z-50 flex max-h-[92dvh] flex-col rounded-t-2xl border border-line bg-surface shadow-xl sm:inset-auto sm:top-1/2 sm:left-1/2 sm:w-full sm:max-w-lg sm:-translate-x-1/2 sm:-translate-y-1/2 sm:rounded-2xl lg:left-[calc(50%+9rem)]"
		>
			<div class="shrink-0 px-6 pt-6 pb-1">
				<div class="flex items-start justify-between gap-4">
					<Dialog.Title level={2} class="text-2xl font-bold">{title}</Dialog.Title>
					<Dialog.Close class="btn-quiet -mt-2 -mr-3 size-11 px-0" aria-label={m.close()}>
						<X class="size-5" aria-hidden="true" />
					</Dialog.Close>
				</div>
				{#if description}
					<Dialog.Description class="mt-1 text-muted">{description}</Dialog.Description>
				{/if}
			</div>
			<!-- The scroll padding keeps a focused field clear of a form's footer:
			two stacked buttons on phones, one row from 640 px. -->
			<div class="min-h-0 flex-1 scroll-pb-36 overflow-y-auto px-6 pb-6 sm:scroll-pb-24">
				{@render children()}
			</div>
		</Dialog.Content>
	</Dialog.Portal>
</Dialog.Root>
