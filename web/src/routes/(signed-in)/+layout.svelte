<script lang="ts">
	import { page } from '$app/state';

	import GroupSidebar from '#lib/features/groups/GroupSidebar.svelte';
	import AccountPending from '#lib/features/session/AccountPending.svelte';
	import SignIn from '#lib/features/session/SignIn.svelte';
	import TopBar from '#lib/features/shell/TopBar.svelte';

	import type { LayoutProps } from './$types';

	let { data, children }: LayoutProps = $props();
</script>

{#if data.user && !data.user.approved}
	<AccountPending />
{:else if data.user}
	<TopBar user={data.user} />
	<!-- One column on phones and tablets; from 1024 px the groups in a
	column of their own on the left, from the top bar to the bottom. -->
	<div
		class="mx-auto max-w-3xl lg:grid lg:min-h-[calc(100dvh-4rem)] lg:max-w-none lg:grid-cols-[18rem_minmax(0,1fr)] print:max-w-none"
	>
		<aside class="hidden border-r border-line bg-sunken print:hidden lg:block">
			<!-- The column itself is sunken; what is sunken inside it, such
			as a hovered row or button, lifts to the surface instead. -->
			<div
				class="sticky top-0 max-h-dvh overflow-y-auto px-3 py-8 [--color-sunken:var(--color-surface)]"
			>
				<GroupSidebar
					groups={data.groups}
					defaultCurrency={data.user.defaultCurrency}
					group={page.data.group ?? null}
					invites={page.data.invites ?? []}
				/>
			</div>
		</aside>
		<main class="min-w-0 px-4 pt-8 pb-16 sm:px-6 lg:px-10 print:p-0">
			<div class="lg:mx-auto lg:max-w-screen-xl print:max-w-none">
				{@render children()}
			</div>
		</main>
	</div>
{:else}
	<SignIn />
{/if}
