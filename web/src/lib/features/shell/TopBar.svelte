<script lang="ts">
	import { resolve } from '$app/paths';

	import Mark from '#lib/features/brand/Mark.svelte';
	import type { CurrentUser } from '#lib/features/session/current-user.js';
	import { m } from '#lib/paraglide/messages.js';

	import UserMenu from './UserMenu.svelte';

	let { user }: { user: CurrentUser } = $props();
</script>

<header class="border-b border-line bg-paper print:hidden">
	<div
		class="mx-auto flex h-16 max-w-3xl items-center justify-between gap-4 px-4 sm:px-6 lg:max-w-none"
	>
		<a
			href={resolve('/(signed-in)')}
			class="flex items-center gap-2 rounded text-2xl font-extrabold tracking-tight [font-stretch:75%]"
		>
			<Mark class="size-8 text-accent" />
			{m.app_name()}
		</a>
		<UserMenu {user} />
	</div>
</header>
