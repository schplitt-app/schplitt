<script lang="ts">
	import { AlertDialog } from 'bits-ui';

	import { errorMessage } from '#lib/api/error-message.js';
	import { m } from '#lib/paraglide/messages.js';

	let {
		open = $bindable(),
		title,
		question,
		confirmLabel,
		onconfirm
	}: {
		open: boolean;
		title: string;
		question: string;
		/** The button that does it, e.g. "Delete"; drawn as dangerous. */
		confirmLabel: string;
		/**
		 * Does it; a thrown error is shown in the dialog, which stays open.
		 * Until it finishes, the dialog cannot be closed, so its answer
		 * always belongs to the question shown.
		 */
		onconfirm: () => Promise<void>;
	} = $props();

	let busy = $state(false);
	let error: string | null = $state(null);

	async function confirm() {
		busy = true;
		error = null;
		try {
			await onconfirm();
			open = false;
		} catch (cause) {
			error = errorMessage(cause);
		} finally {
			busy = false;
		}
	}
</script>

<AlertDialog.Root bind:open onOpenChange={() => (error = null)}>
	<AlertDialog.Portal>
		<AlertDialog.Overlay class="fixed inset-0 z-50 bg-black/40" />
		<AlertDialog.Content
			class="fixed top-1/2 left-1/2 z-50 w-[calc(100%-2rem)] max-w-sm -translate-x-1/2 -translate-y-1/2 rounded-2xl border border-line bg-surface p-6 shadow-xl"
			escapeKeydownBehavior={busy ? 'ignore' : 'close'}
		>
			<AlertDialog.Title level={2} class="text-xl font-bold">{title}</AlertDialog.Title>
			<AlertDialog.Description class="mt-2 text-muted">{question}</AlertDialog.Description>
			{#if error}
				<p role="alert" class="mt-4 rounded-lg border border-danger/40 px-4 py-3 text-danger">
					{error}
				</p>
			{/if}
			<div class="mt-6 flex flex-col-reverse gap-2 sm:flex-row sm:justify-end">
				<AlertDialog.Cancel type="button" class="btn-quiet" disabled={busy}
					>{m.cancel()}</AlertDialog.Cancel
				>
				<AlertDialog.Action
					type="button"
					class="btn bg-danger text-paper hover:bg-danger/90"
					disabled={busy}
					onclick={confirm}
				>
					{confirmLabel}
				</AlertDialog.Action>
			</div>
		</AlertDialog.Content>
	</AlertDialog.Portal>
</AlertDialog.Root>
