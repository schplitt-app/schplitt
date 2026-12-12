<script lang="ts">
	import Check from '@lucide/svelte/icons/check';
	import Copy from '@lucide/svelte/icons/copy';

	import { m } from '#lib/paraglide/messages.js';

	let { endpoint }: { endpoint: string } = $props();

	let copied = $state(false);
	let error: string | null = $state(null);
	let copiedTimer: ReturnType<typeof setTimeout> | undefined;

	async function copy() {
		try {
			await navigator.clipboard.writeText(endpoint);
			error = null;
			copied = true;
			clearTimeout(copiedTimer);
			copiedTimer = setTimeout(() => (copied = false), 2000);
		} catch {
			// Without clipboard access the address can still be selected by hand.
			error = m.ai_apps_copy_failed();
		}
	}
</script>

<div class="flex flex-col gap-5">
	<div class="flex flex-col gap-1.5">
		<label for="ai-apps-endpoint" class="font-semibold">{m.ai_apps_endpoint()}</label>
		<div class="flex flex-wrap gap-2">
			<input
				id="ai-apps-endpoint"
				class="field min-w-0 flex-1 font-mono text-sm"
				value={endpoint}
				readonly
				onfocus={(event) => event.currentTarget.select()}
			/>
			<button type="button" class="btn-primary" onclick={copy}>
				{#if copied}
					<Check class="size-5" aria-hidden="true" />
					{m.ai_apps_copied()}
				{:else}
					<Copy class="size-5" aria-hidden="true" />
					{m.ai_apps_copy()}
				{/if}
			</button>
		</div>
		<!-- Read out once copying worked, without moving focus. -->
		<p class="sr-only" aria-live="polite">{copied ? m.ai_apps_copied() : ''}</p>
	</div>

	{#if error}
		<p role="alert" class="rounded-lg border border-danger/40 px-4 py-3 text-danger">{error}</p>
	{/if}

	<ol class="flex max-w-prose list-decimal flex-col gap-2 pl-5">
		<li>{m.ai_apps_step_add()}</li>
		<li>{m.ai_apps_step_sign_in()}</li>
		<li>{m.ai_apps_step_phone()}</li>
	</ol>
	<p class="max-w-prose text-sm text-muted">{m.ai_apps_privacy()}</p>
</div>
