<script lang="ts">
	import { invalidate } from '$app/navigation';

	import PendingAccountList from '#lib/features/accounts/PendingAccountList.svelte';
	import { m } from '#lib/paraglide/messages.js';

	import type { PageProps } from './$types';

	let { data }: PageProps = $props();
</script>

<svelte:head>
	<title>{m.menu_accounts()} – {m.app_name()}</title>
</svelte:head>

<h1 class="text-3xl font-bold">{m.menu_accounts()}</h1>
<p class="mt-2 max-w-prose text-muted">{m.accounts_intro()}</p>

<PendingAccountList accounts={data.accounts} onchange={() => invalidate('app:pending-accounts')} />
