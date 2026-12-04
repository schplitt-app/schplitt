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
		<Dialog.Overlay class="fixed inset-0 z-40 bg-black/40" />
		<Dialog.Content
			class="fixed inset-x-0 bottom-0 z-50 max-h-[92dvh] overflow-y-auto rounded-t-2xl border border-line bg-surface p-6 shadow-xl sm:inset-auto sm:top-1/2 sm:left-1/2 sm:w-full sm:max-w-lg sm:-translate-x-1/2 sm:-translate-y-1/2 sm:rounded-2xl"
		>
			<div class="flex items-start justify-between gap-4">
				<Dialog.Title level={2} class="text-2xl font-bold">{title}</Dialog.Title>
				<Dialog.Close class="btn-quiet -mt-2 -mr-3 size-11 px-0" aria-label={m.close()}>
					<X class="size-5" aria-hidden="true" />
				</Dialog.Close>
			</div>
			{#if description}
				<Dialog.Description class="mt-1 text-muted">{description}</Dialog.Description>
			{/if}
			{@render children()}
		</Dialog.Content>
	</Dialog.Portal>
</Dialog.Root>
