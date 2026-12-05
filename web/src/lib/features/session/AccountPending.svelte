<script lang="ts">
	import { invalidate } from '$app/navigation';
	import { page } from '$app/state';
	import Mark from '#lib/features/brand/Mark.svelte';
	import LegalLinks from '#lib/features/legal/LegalLinks.svelte';
	import { m } from '#lib/paraglide/messages.js';

	import { LOGOUT_ACTION } from './current-user.js';

	let checking = $state(false);

	async function check() {
		checking = true;
		try {
			await invalidate('app:session');
		} finally {
			checking = false;
		}
	}
</script>

<svelte:head>
	<title>{m.account_pending_title()} – {m.app_name()}</title>
</svelte:head>

<!-- Instead of the app while an admin has not approved the account yet
     (ADR 0004); the server refuses everything else meanwhile. -->
<main class="mx-auto flex min-h-dvh max-w-xl flex-col justify-center gap-8 px-6 py-16">
	<Mark class="size-16 text-accent" />
	<h1 class="text-3xl font-bold">{m.account_pending_title()}</h1>
	<p class="max-w-prose text-lg text-muted">{m.account_pending_text()}</p>
	<div class="flex flex-wrap gap-3">
		<button type="button" class="btn-primary" disabled={checking} onclick={check}>
			{m.account_pending_check()}
		</button>
		<!-- A form post sends the Origin header the server checks (ADR 0002). -->
		<form method="post" action={LOGOUT_ACTION}>
			<button type="submit" class="btn-quiet">{m.sign_out()}</button>
		</form>
	</div>
	<LegalLinks links={page.data.legalLinks ?? Promise.resolve({})} class="mt-8" />
</main>
