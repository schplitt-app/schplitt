<script lang="ts">
	import { m } from '#lib/paraglide/messages.js';

	let {
		error,
		saving,
		saveLabel,
		oncancel
	}: {
		error: string | null;
		saving: boolean;
		/** Read out instead of "Save". */
		saveLabel?: string;
		oncancel: () => void;
	} = $props();
</script>

<!-- What went wrong, and the two ways out of a form in a settings modal. -->
{#if error}
	<p role="alert" class="rounded-lg border border-danger/40 px-4 py-3 text-danger">{error}</p>
{/if}

<div class="flex flex-wrap items-center justify-end gap-2">
	<button type="button" class="btn-quiet" disabled={saving} onclick={oncancel}>{m.cancel()}</button>
	<button type="submit" class="btn-primary" disabled={saving} aria-label={saveLabel}
		>{m.save()}</button
	>
</div>
