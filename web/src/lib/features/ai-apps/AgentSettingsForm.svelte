<script lang="ts">
	import Check from '@lucide/svelte/icons/check';
	import Copy from '@lucide/svelte/icons/copy';
	import { untrack } from 'svelte';

	import { errorMessage } from '#lib/api/error-message.js';
	import { m } from '#lib/paraglide/messages.js';
	import { getLocale } from '#lib/paraglide/runtime.js';

	import AgentAccessSlider from './AgentAccessSlider.svelte';
	import {
		DEFAULT_KEY_DAYS,
		MAX_KEY_DAYS,
		createAgentKey,
		decideAgentApp,
		getAgentSettings,
		isValidKeyName,
		removeAgentApp,
		revokeAgentKey,
		setAgentAccess,
		type AgentApp,
		type AgentKey,
		type AgentSettings,
		type CreatedAgentKey
	} from './ai-access.js';

	/** Bound, so what changes here is still there when the form opens again. */
	let { settings = $bindable() }: { settings: AgentSettings } = $props();

	/** How often the page looks for apps that just signed in. */
	const REFRESH_MS = 10_000;

	const dates = new Intl.DateTimeFormat(getLocale(), { dateStyle: 'medium' });

	let access = $state(untrack(() => settings.access));
	let busy = $state(false);
	/** Counts the user's changes, so that a look started before one is dropped. */
	let changes = 0;
	let error: string | null = $state(null);

	let keyName = $state('');
	let keyDays = $state(DEFAULT_KEY_DAYS);
	let keyTouched = $state(false);
	let created: CreatedAgentKey | null = $state(null);
	let copied = $state(false);

	const pending = $derived(settings.apps.filter((app) => app.status === 'pending'));
	const decided = $derived(settings.apps.filter((app) => app.status !== 'pending'));
	/** Approved apps and working keys count against the server's limit. */
	const used = $derived(
		settings.apps.filter((app) => app.status === 'approved').length + settings.keys.length
	);
	const keyNameInvalid = $derived(keyTouched && !isValidKeyName(keyName));
	const keyDaysInvalid = $derived(
		!Number.isInteger(keyDays) || keyDays < 1 || keyDays > MAX_KEY_DAYS
	);

	/** Runs one change at a time, then shows the settings as the server has them. */
	async function run(change: () => Promise<unknown>) {
		if (busy) return;
		busy = true;
		changes += 1;
		error = null;
		try {
			await change();
			settings = (await getAgentSettings()) ?? settings;
			access = settings.access;
		} catch (cause) {
			error = errorMessage(cause);
		} finally {
			busy = false;
		}
	}

	/**
	 * An app shows up once it called Schplitt after signing in, often while
	 * this page is open in another tab or app: look again every few seconds
	 * while the page is visible, and when it comes back into view.
	 */
	async function refresh() {
		// Not while the user moves the slider or a change runs.
		if (busy || access !== settings.access || document.visibilityState !== 'visible') return;
		const seen = changes;
		try {
			const latest = await getAgentSettings();
			// A change the user made meanwhile brought a newer result.
			if (latest && seen === changes) {
				settings = latest;
				access = latest.access;
			}
		} catch {
			// The next look or the user's next change shows what is wrong.
		}
	}

	$effect(() => {
		const timer = setInterval(refresh, REFRESH_MS);
		const onVisible = () => void refresh();
		document.addEventListener('visibilitychange', onVisible);
		window.addEventListener('focus', onVisible);
		return () => {
			clearInterval(timer);
			document.removeEventListener('visibilitychange', onVisible);
			window.removeEventListener('focus', onVisible);
		};
	});

	function changeAccess(level: AgentSettings['access']) {
		void run(() => setAgentAccess(level));
	}

	function appName(app: AgentApp): string {
		return app.origin && app.origin !== app.name ? `${app.name} (${app.origin})` : app.name;
	}

	function statusLabel(app: AgentApp): string {
		return app.status === 'approved' ? m.ai_app_approved() : m.ai_app_rejected();
	}

	function keyLine(key: AgentKey): string {
		return m.ai_key_expires({ date: dates.format(new Date(key.expiresAt)) });
	}

	async function submitKey(event: SubmitEvent) {
		event.preventDefault();
		keyTouched = true;
		if (!isValidKeyName(keyName) || keyDaysInvalid) return;
		const name = keyName;
		const days = keyDays;
		await run(async () => {
			created = await createAgentKey(name, days);
			copied = false;
			keyName = '';
			keyDays = DEFAULT_KEY_DAYS;
			keyTouched = false;
		});
	}

	async function copyToken() {
		if (!created) return;
		try {
			await navigator.clipboard.writeText(created.token);
			copied = true;
		} catch {
			// The token can still be selected by hand.
			error = m.ai_apps_copy_failed();
		}
	}
</script>

<div class="flex flex-col gap-8">
	<AgentAccessSlider
		id="ai-access"
		label={m.ai_access_title()}
		hint={m.ai_access_hint()}
		bind:value={access}
		disabled={busy}
		onchange={changeAccess}
	/>

	<p class="max-w-prose text-sm text-muted">
		{m.ai_clients_limit({ used, max: settings.maxClients })}
	</p>

	{#if error}
		<p role="alert" class="rounded-lg border border-danger/40 px-4 py-3 text-danger">{error}</p>
	{/if}

	{#if pending.length > 0}
		<section class="flex flex-col gap-3" aria-labelledby="ai-pending-title">
			<h3 id="ai-pending-title" class="font-semibold">{m.ai_apps_pending()}</h3>
			<p class="max-w-prose text-sm text-muted">{m.ai_apps_pending_hint()}</p>
			<ul class="flex flex-col gap-3">
				{#each pending as app (app.id)}
					<li class="flex flex-wrap items-center gap-3 rounded-lg bg-sunken px-4 py-3">
						<span class="min-w-0 flex-1">
							<span class="block font-semibold break-words">{app.name}</span>
							<span class="block text-sm break-words text-muted">
								{app.origin ? m.ai_app_origin({ origin: app.origin }) : m.ai_app_origin_unknown()}
							</span>
						</span>
						<button
							type="button"
							class="btn-primary"
							disabled={busy}
							onclick={() => run(() => decideAgentApp(app, true))}
							aria-label={m.ai_app_approve_named({ name: appName(app) })}
							>{m.ai_app_approve()}</button
						>
						<button
							type="button"
							class="btn-quiet"
							disabled={busy}
							onclick={() => run(() => decideAgentApp(app, false))}
							aria-label={m.ai_app_reject_named({ name: appName(app) })}>{m.ai_app_reject()}</button
						>
					</li>
				{/each}
			</ul>
		</section>
	{/if}

	{#if decided.length > 0}
		<section class="flex flex-col gap-3" aria-labelledby="ai-connected-title">
			<h3 id="ai-connected-title" class="font-semibold">{m.ai_apps_connected()}</h3>
			<ul class="flex flex-col gap-2">
				{#each decided as app (app.id)}
					<li class="flex flex-wrap items-center gap-3">
						<span class="min-w-0 flex-1">
							<span class="block break-words">{appName(app)}</span>
							<span class="block text-sm text-muted">{statusLabel(app)}</span>
						</span>
						{#if app.status === 'rejected'}
							<button
								type="button"
								class="btn-quiet"
								disabled={busy}
								onclick={() => run(() => decideAgentApp(app, true))}
								aria-label={m.ai_app_approve_named({ name: appName(app) })}
								>{m.ai_app_approve()}</button
							>
						{/if}
						<button
							type="button"
							class="btn-quiet"
							disabled={busy}
							onclick={() => run(() => removeAgentApp(app))}
							aria-label={m.ai_app_remove_named({ name: appName(app) })}>{m.ai_app_remove()}</button
						>
					</li>
				{/each}
			</ul>
		</section>
	{/if}

	<section class="flex flex-col gap-3" aria-labelledby="ai-keys-title">
		<h3 id="ai-keys-title" class="font-semibold">{m.ai_keys_title()}</h3>
		<p class="max-w-prose text-sm text-muted">{m.ai_keys_hint()}</p>

		{#if created}
			<div class="flex flex-col gap-1.5 rounded-lg bg-sunken px-4 py-3">
				<label for="ai-key-token" class="font-semibold">
					{m.ai_key_created({ name: created.key.name })}
				</label>
				<div class="flex flex-wrap gap-2">
					<input
						id="ai-key-token"
						class="field min-w-0 flex-1 font-mono text-sm"
						value={created.token}
						readonly
						onfocus={(event) => event.currentTarget.select()}
						aria-describedby="ai-key-token-hint"
					/>
					<button type="button" class="btn-primary" onclick={copyToken}>
						{#if copied}
							<Check class="size-5" aria-hidden="true" />
							{m.ai_apps_copied()}
						{:else}
							<Copy class="size-5" aria-hidden="true" />
							{m.ai_apps_copy()}
						{/if}
					</button>
				</div>
				<p id="ai-key-token-hint" class="text-sm text-muted">{m.ai_key_once()}</p>
				<p class="sr-only" aria-live="polite">{copied ? m.ai_apps_copied() : ''}</p>
			</div>
		{/if}

		{#if settings.keys.length > 0}
			<ul class="flex flex-col gap-2">
				{#each settings.keys as key (key.id)}
					<li class="flex flex-wrap items-center gap-3">
						<span class="min-w-0 flex-1">
							<span class="block break-words">{key.name}</span>
							<span class="block text-sm text-muted">{keyLine(key)}</span>
						</span>
						<button
							type="button"
							class="btn-quiet"
							disabled={busy}
							onclick={() =>
								run(async () => {
									await revokeAgentKey(key);
									if (created?.key.id === key.id) created = null;
								})}
							aria-label={m.ai_key_revoke_named({ name: key.name })}>{m.ai_key_revoke()}</button
						>
					</li>
				{/each}
			</ul>
		{/if}

		<form class="flex flex-wrap items-end gap-3" onsubmit={submitKey} novalidate>
			<div class="flex min-w-48 flex-1 flex-col gap-1.5">
				<label for="ai-key-name">{m.ai_key_name()}</label>
				<input
					id="ai-key-name"
					class="field"
					bind:value={keyName}
					onblur={() => (keyTouched = true)}
					autocomplete="off"
					required
					aria-invalid={keyNameInvalid}
				/>
			</div>
			<div class="flex w-28 flex-col gap-1.5">
				<label for="ai-key-days">{m.ai_key_days()}</label>
				<input
					id="ai-key-days"
					class="field"
					type="number"
					min="1"
					max={MAX_KEY_DAYS}
					bind:value={keyDays}
					aria-invalid={keyDaysInvalid}
				/>
			</div>
			<button type="submit" class="btn-quiet" disabled={busy}>{m.ai_key_create()}</button>
		</form>
		{#if keyNameInvalid}
			<p class="text-sm text-danger">{m.ai_key_name_invalid()}</p>
		{/if}
		{#if keyDaysInvalid}
			<p class="text-sm text-danger">{m.ai_key_days_invalid({ max: MAX_KEY_DAYS })}</p>
		{/if}
	</section>
</div>
