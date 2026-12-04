<script lang="ts">
	import MembersSection from '#lib/features/groups/MembersSection.svelte';
	import { m } from '#lib/paraglide/messages.js';

	import type { PageProps } from './$types';

	let { data }: PageProps = $props();
</script>

<svelte:head>
	{#if data.group}
		<title>{m.nav_members()} – {data.group.name} – {m.app_name()}</title>
	{/if}
</svelte:head>

<!-- Narrow screens only: from 1024 px the members are in the left column. -->
{#if data.group}
	<div class="mt-8">
		<MembersSection group={data.group} invites={data.invites} />
	</div>
{/if}
