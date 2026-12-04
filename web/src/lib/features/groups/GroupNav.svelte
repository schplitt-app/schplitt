<script lang="ts">
	import { resolve } from '$app/paths';
	import { page } from '$app/state';
	import ChartColumn from '@lucide/svelte/icons/chart-column';
	import ReceiptText from '@lucide/svelte/icons/receipt-text';
	import Users from '@lucide/svelte/icons/users';
	import Wallet from '@lucide/svelte/icons/wallet';

	import { m } from '#lib/paraglide/messages.js';

	let { groupId }: { groupId: string } = $props();

	// The same four tabs as in the app. Where there is room, columns take
	// over: from 1024 px the members are on the left, from 1280 px the
	// balances next to the entries.
	const tabs = $derived([
		{
			id: '/(signed-in)/groups/[groupId]',
			href: resolve('/(signed-in)/groups/[groupId]', { groupId }),
			label: m.nav_entries(),
			icon: ReceiptText,
			hidden: ''
		},
		{
			id: '/(signed-in)/groups/[groupId]/balances',
			href: resolve('/(signed-in)/groups/[groupId]/balances', { groupId }),
			label: m.nav_balances(),
			icon: Wallet,
			hidden: 'xl:hidden'
		},
		{
			id: '/(signed-in)/groups/[groupId]/statistics',
			href: resolve('/(signed-in)/groups/[groupId]/statistics', { groupId }),
			label: m.nav_statistics(),
			icon: ChartColumn,
			hidden: ''
		},
		{
			id: '/(signed-in)/groups/[groupId]/members',
			href: resolve('/(signed-in)/groups/[groupId]/members', { groupId }),
			label: m.nav_members(),
			icon: Users,
			hidden: 'lg:hidden'
		}
	]);
</script>

<nav aria-label={m.nav_group()}>
	<ul class="grid grid-cols-4 border-b border-line sm:flex sm:gap-1">
		{#each tabs as tab (tab.id)}
			{@const current = page.route.id === tab.id}
			<li class={['min-w-0', tab.hidden]}>
				<a
					href={tab.href}
					aria-current={current ? 'page' : undefined}
					class={[
						'-mb-px flex min-h-14 flex-col items-center justify-center gap-1 border-b-2 px-1 text-xs font-semibold sm:min-h-11 sm:flex-row sm:gap-2 sm:px-3 sm:text-base',
						current ? 'border-accent text-ink' : 'border-transparent text-muted hover:text-ink'
					]}
				>
					<tab.icon class={['size-5 shrink-0', current && 'text-accent']} aria-hidden="true" />
					<span class="max-w-full truncate">{tab.label}</span>
				</a>
			</li>
		{/each}
	</ul>
</nav>
