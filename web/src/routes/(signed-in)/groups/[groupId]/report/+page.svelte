<script lang="ts">
	import { resolve } from '$app/paths';
	import ArrowLeft from '@lucide/svelte/icons/arrow-left';
	import Printer from '@lucide/svelte/icons/printer';

	import GroupReport from '#lib/features/export/GroupReport.svelte';
	import { m } from '#lib/paraglide/messages.js';

	import type { PageProps } from './$types';

	let { data }: PageProps = $props();
</script>

<svelte:head>
	{#if data.group}
		<title>{m.report_title()} – {data.group.name} – {m.app_name()}</title>
	{/if}
</svelte:head>

{#if data.group && data.balances && data.entries}
	{@const group = data.group}

	<div class="mt-8 flex flex-wrap items-center gap-3 print:hidden">
		<button type="button" class="btn-primary" onclick={() => window.print()}>
			<Printer class="size-5" aria-hidden="true" />
			{m.report_print()}
		</button>
		<a
			href={resolve('/(signed-in)/groups/[groupId]/settings', { groupId: group.id })}
			class="btn-quiet"
		>
			<ArrowLeft class="size-5" aria-hidden="true" />
			{m.report_back()}
		</a>
	</div>
	<p class="mt-2 max-w-prose text-sm text-muted print:hidden">{m.report_print_hint()}</p>

	<div
		class="mt-8 rounded-2xl border border-line bg-surface p-6 print:mt-0 print:border-0 print:p-0"
	>
		<GroupReport
			{group}
			balances={data.balances}
			categories={data.categories}
			currencies={data.currencies}
			entries={data.entries}
		/>
	</div>
{/if}
