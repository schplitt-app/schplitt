<script lang="ts">
	import type { ComponentProps, Snippet } from 'svelte';

	import FormDialog from '#lib/features/shell/FormDialog.svelte';

	import type { SettingsModal } from './settings-modal.svelte.js';
	import SettingsCard from './SettingsCard.svelte';

	let {
		id,
		modal,
		icon,
		title,
		summary,
		description,
		children
	}: {
		/** The hash that opens the topic. */
		id: string;
		modal: SettingsModal;
		icon: ComponentProps<typeof SettingsCard>['icon'];
		title: string;
		summary?: string;
		description?: string;
		/** The settings, created each time the modal opens. */
		children: Snippet;
	} = $props();
</script>

<!-- One topic of a settings page: its card, and the modal the card opens. -->
<SettingsCard {icon} {title} {summary} href="#{id}" onclick={() => modal.opening()} />
<FormDialog
	bind:open={
		() => modal.open === id,
		(open) => {
			if (!open) modal.close();
		}
	}
	{title}
	{description}
>
	<div class="mt-6">
		{@render children()}
	</div>
</FormDialog>
