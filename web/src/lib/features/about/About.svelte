<script lang="ts">
	import Check from '@lucide/svelte/icons/check';
	import Copy from '@lucide/svelte/icons/copy';

	import LegalLinks from '#lib/features/legal/LegalLinks.svelte';
	import type { LegalLinks as Links } from '#lib/features/legal/legal-links.js';
	import { m } from '#lib/paraglide/messages.js';

	import {
		browserName,
		fetchLicenses,
		LICENSE_URL,
		type PackageLicense,
		report,
		SOURCE_URL,
		WEB_VERSION
	} from './about.js';

	let {
		serverVersion,
		legalLinks
	}: {
		/** `null` if the server doesn't tell. */
		serverVersion: Promise<string | null>;
		legalLinks: Promise<Links>;
	} = $props();

	const userAgent = navigator.userAgent;

	let copied = $state(false);
	let error: string | null = $state(null);
	let copiedTimer: ReturnType<typeof setTimeout> | undefined;
	/** Loaded only when someone wants to see them. */
	let licenses: Promise<PackageLicense[]> | undefined = $state();

	/** `undefined` while the server hasn't answered. */
	let server: string | null | undefined = $state();
	$effect(() => {
		void serverVersion.then((version) => (server = version));
	});

	async function copy() {
		try {
			// Right in the click, as Safari asks, so it doesn't wait for the server.
			await navigator.clipboard.writeText(report(server ?? null, userAgent));
			error = null;
			copied = true;
			clearTimeout(copiedTimer);
			copiedTimer = setTimeout(() => (copied = false), 2000);
		} catch {
			error = m.about_copy_failed();
		}
	}
</script>

{#snippet row(label: string, value: string)}
	<div class="flex flex-wrap justify-between gap-x-6 py-2.5">
		<dt class="text-muted">{label}</dt>
		<dd class="font-medium break-words">{value}</dd>
	</div>
{/snippet}

<dl class="divide-y divide-line border-y border-line">
	{@render row(m.about_web_version(), WEB_VERSION)}
	{#if server !== undefined}
		{@render row(m.about_server_version(), server ?? m.about_unknown())}
	{/if}
	{@render row(m.about_browser(), browserName(userAgent))}
</dl>

<button type="button" class="mt-4 btn-quiet" onclick={copy}>
	{#if copied}
		<Check class="size-5" aria-hidden="true" />
		{m.about_copied()}
	{:else}
		<Copy class="size-5" aria-hidden="true" />
		{m.about_copy()}
	{/if}
</button>
<!-- Read out once copying worked, without moving focus. -->
<p class="sr-only" aria-live="polite">{copied ? m.about_copied() : ''}</p>
<p class="mt-2 max-w-prose text-sm text-muted">{m.about_copy_hint()}</p>
{#if error}
	<p role="alert" class="mt-4 rounded-lg border border-danger/40 px-4 py-3 text-danger">{error}</p>
{/if}

<LegalLinks links={legalLinks} class="mt-8" />

<h3 class="mt-8 text-lg font-bold">{m.about_licenses()}</h3>
<p class="mt-1 max-w-prose text-muted">{m.about_license_own()}</p>
<p class="mt-2 flex flex-wrap gap-x-6 gap-y-2 text-sm text-muted">
	<a href={LICENSE_URL} rel="external" class="underline hover:text-ink">AGPL-3.0-or-later</a>
	<a href={SOURCE_URL} rel="external" class="underline hover:text-ink">{m.about_source()}</a>
</p>

<details
	class="mt-4"
	ontoggle={(event) => {
		// Loaded anew each time, so that a failure is not final.
		licenses = event.currentTarget.open ? fetchLicenses() : undefined;
	}}
>
	<summary class="cursor-pointer font-semibold">{m.about_packages()}</summary>
	{#if licenses}
		{#await licenses then packages}
			<ul class="mt-3 divide-y divide-line border-y border-line">
				{#each packages as entry (`${entry.name}@${entry.version}`)}
					<li>
						<details class="py-2">
							<summary class="cursor-pointer text-sm break-words">
								{entry.name}
								{entry.version}
								{#if entry.license}<span class="text-muted">· {entry.license}</span>{/if}
							</summary>
							<pre class="mt-2 text-xs whitespace-pre-wrap text-muted">{entry.text ??
									entry.license}</pre>
						</details>
					</li>
				{/each}
			</ul>
		{:catch}
			<p role="alert" class="mt-3 text-danger">{m.about_packages_failed()}</p>
		{/await}
	{/if}
</details>
