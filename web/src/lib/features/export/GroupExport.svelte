<script lang="ts">
	import { resolve } from '$app/paths';
	import FileText from '@lucide/svelte/icons/file-text';
	import Sheet from '@lucide/svelte/icons/sheet';

	import { errorMessage } from '#lib/api/error-message.js';
	import type { Category } from '#lib/features/categories/categories.js';
	import type { Currency } from '#lib/features/currencies/currencies.js';
	import { today } from '#lib/features/entries/dates.js';
	import type { Group } from '#lib/features/groups/groups.js';
	import { m } from '#lib/paraglide/messages.js';
	import { getLocale } from '#lib/paraglide/runtime.js';

	import { download, exportFileName, listAllEntries, toCsv } from './export.js';

	let {
		group,
		categories,
		currencies
	}: { group: Group; categories: Category[]; currencies: Currency[] } = $props();

	let busy = $state(false);
	let error: string | null = $state(null);

	async function exportCsv() {
		busy = true;
		error = null;
		try {
			const entries = await listAllEntries(group.id);
			const csv = toCsv({ group, categories, currencies, entries, locale: getLocale() });
			download(csv, exportFileName(group.name, today(), 'csv'), 'text/csv;charset=utf-8');
		} catch (cause) {
			error = errorMessage(cause);
		} finally {
			busy = false;
		}
	}
</script>

<div class="flex flex-wrap gap-3">
	<button
		type="button"
		class="btn-quiet border border-line"
		disabled={busy}
		aria-busy={busy}
		onclick={exportCsv}
	>
		<Sheet class="size-5" aria-hidden="true" />
		{m.export_csv()}
	</button>
	<a
		href={resolve('/(signed-in)/groups/[groupId]/report', { groupId: group.id })}
		class="btn-quiet border border-line"
	>
		<FileText class="size-5" aria-hidden="true" />
		{m.export_report()}
	</a>
</div>
{#if error}
	<p role="alert" class="mt-3 rounded-lg border border-danger/40 px-4 py-3 text-danger">{error}</p>
{/if}
