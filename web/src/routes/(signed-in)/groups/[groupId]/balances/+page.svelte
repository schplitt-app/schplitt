<script lang="ts">
	import { invalidate } from '$app/navigation';

	import type { Transfer } from '#lib/features/balances/balances.js';
	import BalancesPanel from '#lib/features/balances/BalancesPanel.svelte';
	import PaymentForm from '#lib/features/payments/PaymentForm.svelte';
	import FormDialog from '#lib/features/shell/FormDialog.svelte';
	import { m } from '#lib/paraglide/messages.js';

	import type { PageProps } from './$types';

	let { data }: PageProps = $props();

	let recording: Transfer | null = $state(null);
	let dialogOpen = $state(false);

	function record(transfer: Transfer) {
		recording = transfer;
		dialogOpen = true;
	}

	async function done() {
		dialogOpen = false;
		await invalidate('app:balances');
	}
</script>

<svelte:head>
	{#if data.group}
		<title>{m.nav_balances()} – {data.group.name} – {m.app_name()}</title>
	{/if}
</svelte:head>

{#if data.group && data.balances}
	{@const group = data.group}

	<div class="mt-8">
		<BalancesPanel
			{group}
			balances={data.balances}
			currencies={data.currencies}
			reminders={data.reminders}
			onrecord={record}
		/>
	</div>

	<FormDialog
		bind:open={dialogOpen}
		title={m.payment_create_title()}
		description={m.transfer_record_description()}
	>
		<PaymentForm
			{group}
			currencies={data.currencies}
			payment={null}
			suggestion={recording}
			ondone={done}
		/>
	</FormDialog>
{/if}
