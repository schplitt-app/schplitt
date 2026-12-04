<script lang="ts">
	import { errorMessage } from '#lib/api/error-message.js';
	import {
		appendActivities,
		listActivities,
		type ActivityPage
	} from '#lib/features/activity/activity.js';
	import ActivityList from '#lib/features/activity/ActivityList.svelte';
	import { m } from '#lib/paraglide/messages.js';

	import type { PageProps } from './$types';

	let { data }: PageProps = $props();

	// The first page comes from the load function; older pages add to it.
	let loaded: ActivityPage | null = $derived(data.activities);
	let loadingMore = $state(false);
	let moreError: string | null = $state(null);

	async function loadMore() {
		const shown = loaded;
		if (!data.group || !shown?.nextCursor) return;
		loadingMore = true;
		moreError = null;
		try {
			const page = await listActivities(data.group.id, shown.nextCursor);
			// The page was loaded again meanwhile.
			if (loaded !== shown) return;
			loaded = appendActivities(shown, page);
		} catch (cause) {
			moreError = errorMessage(cause);
		} finally {
			loadingMore = false;
		}
	}
</script>

<svelte:head>
	{#if data.group}
		<title>{m.activity_title()} – {data.group.name} – {m.app_name()}</title>
	{/if}
</svelte:head>

{#if data.group && loaded}
	<!-- The layout's heading names the page. -->
	<section class="mt-3" aria-label={m.activity_title()}>
		<p class="max-w-prose text-muted">{m.activity_hint()}</p>
		<div class="mt-6">
			{#if loaded.activities.length === 0}
				<p class="max-w-prose text-lg text-muted">{m.activity_empty()}</p>
			{:else}
				<ActivityList
					group={data.group}
					page={loaded}
					categories={data.categories}
					currencies={data.currencies}
				/>
			{/if}
			{#if moreError}
				<p role="alert" class="mt-4 text-danger">{moreError}</p>
			{/if}
			{#if loaded.nextCursor}
				<button
					type="button"
					class="btn-quiet mt-4 w-full border border-line"
					disabled={loadingMore}
					onclick={loadMore}
				>
					{loadingMore ? m.loading() : m.entries_load_more()}
				</button>
			{/if}
		</div>
	</section>
{/if}
