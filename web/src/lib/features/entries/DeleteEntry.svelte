<script lang="ts">
	import Trash from '@lucide/svelte/icons/trash-2';

	import ConfirmDialog from '#lib/features/shell/ConfirmDialog.svelte';
	import { m } from '#lib/paraglide/messages.js';

	let {
		question,
		ondelete,
		disabled = false
	}: {
		question: string;
		/** Deletes the entry; a thrown error is shown in the dialog. */
		ondelete: () => Promise<void>;
		disabled?: boolean;
	} = $props();

	let open = $state(false);
</script>

<button type="button" class="btn-quiet text-danger" {disabled} onclick={() => (open = true)}>
	<Trash class="size-5" aria-hidden="true" />
	{m.delete()}
</button>

<ConfirmDialog
	bind:open
	title={m.delete_confirm_title()}
	{question}
	confirmLabel={m.delete()}
	onconfirm={ondelete}
/>
