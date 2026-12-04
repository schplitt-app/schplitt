<script lang="ts">
	import X from '@lucide/svelte/icons/x';
	import type { Snippet } from 'svelte';

	import { m } from '#lib/paraglide/messages.js';

	let {
		title,
		description,
		onclose,
		children
	}: {
		title: string;
		description?: string;
		onclose: () => void;
		/** The form; the caller keys the panel, so each entry starts afresh. */
		children: Snippet;
	} = $props();

	const id = $props.id();

	// Like FormDialog, but next to the list instead of over it, so the
	// list stays usable (a non-modal dialog). Focus moves in when it
	// opens; the caller keys the panel, so that is also for each entry.
	function focusOnOpen(node: HTMLElement) {
		node.focus();
	}
</script>

<div
	role="dialog"
	tabindex="-1"
	aria-modal="false"
	aria-labelledby="{id}-title"
	aria-describedby={description ? `${id}-description` : undefined}
	class="rounded-2xl border border-line bg-surface p-6"
	onkeydown={(event) => {
		if (event.key === 'Escape') onclose();
	}}
>
	<div class="flex items-start justify-between gap-4">
		<h2 id="{id}-title" {@attach focusOnOpen} tabindex="-1" class="text-2xl font-bold outline-none">
			{title}
		</h2>
		<button
			type="button"
			class="btn-quiet -mt-2 -mr-3 size-11 px-0"
			aria-label={m.close()}
			onclick={onclose}
		>
			<X class="size-5" aria-hidden="true" />
		</button>
	</div>
	{#if description}
		<p id="{id}-description" class="mt-1 text-muted">{description}</p>
	{/if}
	{@render children()}
</div>
