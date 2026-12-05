<script lang="ts">
	import { goto } from '$app/navigation';
	import { resolve } from '$app/paths';
	import { DropdownMenu } from 'bits-ui';
	import LogOut from '@lucide/svelte/icons/log-out';
	import Settings from '@lucide/svelte/icons/settings';
	import UserCheck from '@lucide/svelte/icons/user-check';

	import { initial } from '#lib/features/people/initial.js';
	import { LOGOUT_ACTION, type CurrentUser } from '#lib/features/session/current-user.js';
	import { m } from '#lib/paraglide/messages.js';
	import { getLocale } from '#lib/paraglide/runtime.js';

	let { user }: { user: CurrentUser } = $props();

	let logoutForm: HTMLFormElement | undefined = $state();

	const avatar = $derived(initial(user.displayName, getLocale()));
</script>

<!-- Outside the menu's portal, so the item below can submit it. A form post
     sends the Origin header the server checks (ADR 0002). -->
<form method="post" action={LOGOUT_ACTION} bind:this={logoutForm} hidden></form>

<DropdownMenu.Root>
	<DropdownMenu.Trigger
		class="flex min-h-11 items-center gap-2 rounded-full py-1 pr-3 pl-1 hover:bg-sunken"
		aria-label={m.menu_account({ name: user.displayName })}
	>
		<span
			aria-hidden="true"
			class="grid size-9 place-items-center rounded-full bg-accent-soft font-bold text-accent"
			>{avatar}</span
		>
		<span class="hidden max-w-40 truncate sm:inline">{user.displayName}</span>
	</DropdownMenu.Trigger>
	<DropdownMenu.Portal>
		<DropdownMenu.Content class="menu-panel" align="end" sideOffset={6}>
			<DropdownMenu.Item class="menu-item" onSelect={() => goto(resolve('/(signed-in)/settings'))}>
				<Settings class="size-4" aria-hidden="true" />
				{m.menu_settings()}
			</DropdownMenu.Item>
			{#if user.admin}
				<DropdownMenu.Item
					class="menu-item"
					onSelect={() => goto(resolve('/(signed-in)/admin/accounts'))}
				>
					<UserCheck class="size-4" aria-hidden="true" />
					{m.menu_accounts()}
				</DropdownMenu.Item>
			{/if}
			<DropdownMenu.Separator class="my-1.5 h-px bg-line" />
			<DropdownMenu.Item class="menu-item" onSelect={() => logoutForm?.requestSubmit()}>
				<LogOut class="size-4" aria-hidden="true" />
				{m.sign_out()}
			</DropdownMenu.Item>
		</DropdownMenu.Content>
	</DropdownMenu.Portal>
</DropdownMenu.Root>
