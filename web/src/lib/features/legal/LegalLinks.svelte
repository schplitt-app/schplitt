<script lang="ts">
	import { m } from '#lib/paraglide/messages.js';

	import type { LegalLinks } from './legal-links.js';

	// The layout passes the promise on, so the page doesn't wait for it.
	let { links, class: className = '' }: { links: Promise<LegalLinks>; class?: string } = $props();
</script>

{#await links then named}
	{#if named.privacyPolicyUrl || named.legalNoticeUrl}
		<!-- The operator's own pages, often on this host but outside the app:
	     rel="external" makes them full page loads. -->
		<nav
			aria-label={m.legal_links()}
			class="flex flex-wrap gap-x-6 gap-y-2 text-sm text-muted {className}"
		>
			{#if named.privacyPolicyUrl}
				<a href={named.privacyPolicyUrl} rel="external" class="underline hover:text-ink"
					>{m.privacy_policy()}</a
				>
			{/if}
			{#if named.legalNoticeUrl}
				<a href={named.legalNoticeUrl} rel="external" class="underline hover:text-ink"
					>{m.legal_notice()}</a
				>
			{/if}
		</nav>
	{/if}
{/await}
