<script lang="ts">
	import { resolve } from '$app/paths';
	import { page } from '$app/state';
	import History from '@lucide/svelte/icons/history';
	import Settings from '@lucide/svelte/icons/settings';

	import { m } from '#lib/paraglide/messages.js';

	let {
		groupId,
		backHref
	}: {
		groupId: string;
		/** Where the open one's button leads back to: the tab it was opened from. */
		backHref: string;
	} = $props();

	// Next to the group's name, as in the app: its activity and settings.
	// The open one stays highlighted, and pressing it again closes it.
	const links = $derived([
		{
			id: '/(signed-in)/groups/[groupId]/activity',
			href: resolve('/(signed-in)/groups/[groupId]/activity', { groupId }),
			label: m.nav_activity(),
			icon: History
		},
		{
			id: '/(signed-in)/groups/[groupId]/settings',
			href: resolve('/(signed-in)/groups/[groupId]/settings', { groupId }),
			label: m.nav_settings(),
			icon: Settings
		}
	]);
</script>

<div class="flex shrink-0 gap-1">
	{#each links as link (link.id)}
		{@const current = page.route.id === link.id}
		<!-- backHref comes resolved from the group's layout. -->
		<!-- eslint-disable svelte/no-navigation-without-resolve -->
		<a
			href={current ? backHref : link.href}
			aria-label={link.label}
			title={link.label}
			aria-current={current ? 'page' : undefined}
			class={[
				'btn-quiet size-11 px-0',
				current && 'bg-accent text-accent-ink hover:bg-accent hover:opacity-90'
			]}
		>
			<link.icon class="size-6" aria-hidden="true" />
		</a>
		<!-- eslint-enable svelte/no-navigation-without-resolve -->
	{/each}
</div>
