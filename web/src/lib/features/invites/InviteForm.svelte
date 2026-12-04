<script lang="ts">
	import { untrack } from 'svelte';
	import Check from '@lucide/svelte/icons/check';
	import Copy from '@lucide/svelte/icons/copy';
	import Share from '@lucide/svelte/icons/share-2';

	import { errorMessage } from '#lib/api/error-message.js';
	import type { Group, Member } from '#lib/features/groups/groups.js';
	import { m } from '#lib/paraglide/messages.js';
	import { getLocale } from '#lib/paraglide/runtime.js';

	import {
		createInvite,
		DEFAULT_LIFETIME,
		formatExpiry,
		inviteLink,
		LIFETIMES,
		USE_LIMITS,
		type CreatedInvite
	} from './invites.js';
	import QrCode from './QrCode.svelte';

	let {
		group,
		placeholder,
		origin,
		oncreated
	}: {
		group: Group;
		/** Makes a personal invite that hands this placeholder over. */
		placeholder: Member | null;
		/** The server's address, which the link starts with. */
		origin: string;
		/** The invite exists; the dialog stays open to share it. */
		oncreated: () => void;
	} = $props();

	const locale = getLocale();
	const forPlaceholder = untrack(() => placeholder);

	let lifetime: number = $state(DEFAULT_LIFETIME);
	// Select values are strings; '' stands for no limit.
	let maxUses = $state('');
	let saving = $state(false);
	let error: string | null = $state(null);
	let created = $state<CreatedInvite | null>(null);
	let copied = $state(false);

	const link = $derived(created ? inviteLink(origin, created.token) : '');
	const canShare = typeof navigator !== 'undefined' && 'share' in navigator;

	/** "1 hour", "7 days" … in the user's language. */
	function lifetimeLabel(hours: number): string {
		const [value, unit] = hours < 24 ? [hours, 'hour'] : [hours / 24, 'day'];
		return new Intl.NumberFormat(locale, { style: 'unit', unit, unitDisplay: 'long' }).format(
			value
		);
	}

	async function submit(event: SubmitEvent) {
		event.preventDefault();
		if (saving) return;
		saving = true;
		error = null;
		try {
			created = await createInvite(group.id, {
				expiresInHours: lifetime,
				maxUses: forPlaceholder ? null : maxUses === '' ? null : Number(maxUses),
				placeholderId: forPlaceholder?.id ?? null
			});
			oncreated();
		} catch (cause) {
			error = errorMessage(cause);
		} finally {
			saving = false;
		}
	}

	let copiedTimer: ReturnType<typeof setTimeout> | undefined;

	async function copy() {
		try {
			await navigator.clipboard.writeText(link);
			error = null;
			copied = true;
			clearTimeout(copiedTimer);
			copiedTimer = setTimeout(() => (copied = false), 2000);
		} catch {
			// Without clipboard access the link can still be selected by hand.
			error = m.invite_copy_failed();
		}
	}

	async function share() {
		try {
			await navigator.share({
				title: group.name,
				text: m.invite_share_text({ group: group.name }),
				url: link
			});
		} catch {
			// Cancelled, or the browser refused; the link stays on screen.
		}
	}
</script>

{#if !created}
	<form class="mt-6 flex flex-col gap-5" onsubmit={submit} novalidate>
		<div class="flex flex-col gap-1.5">
			<label for="invite-lifetime" class="font-semibold">{m.invite_lifetime()}</label>
			<select id="invite-lifetime" class="field" bind:value={lifetime}>
				{#each LIFETIMES as hours (hours)}
					<option value={hours}>{lifetimeLabel(hours)}</option>
				{/each}
			</select>
		</div>

		{#if !forPlaceholder}
			<div class="flex flex-col gap-1.5">
				<label for="invite-uses" class="font-semibold">{m.invite_max_uses()}</label>
				<select id="invite-uses" class="field" bind:value={maxUses}>
					{#each USE_LIMITS as limit (limit)}
						<option value={limit === null ? '' : String(limit)}>
							{limit === null ? m.invite_uses_any() : m.invite_uses_limit({ count: limit })}
						</option>
					{/each}
				</select>
			</div>
		{/if}

		{#if error}
			<p role="alert" class="rounded-lg border border-danger/40 px-4 py-3 text-danger">{error}</p>
		{/if}

		<button type="submit" class="btn-primary sm:self-end" disabled={saving}>
			{m.invite_create_submit()}
		</button>
	</form>
{:else}
	<div class="mt-6 flex flex-col gap-5">
		<div class="flex flex-col gap-1.5">
			<label for="invite-link" class="font-semibold">{m.invite_link()}</label>
			<input
				id="invite-link"
				class="field font-mono text-sm"
				value={link}
				readonly
				onfocus={(event) => event.currentTarget.select()}
				aria-describedby="invite-link-hint"
			/>
			<p id="invite-link-hint" class="text-sm text-muted">
				{m.invite_link_hint({ date: formatExpiry(created.invite.expiresAt, locale) })}
			</p>
		</div>

		<div class="flex flex-wrap gap-2">
			<button type="button" class="btn-primary" onclick={copy}>
				{#if copied}
					<Check class="size-5" aria-hidden="true" />
					{m.invite_copied()}
				{:else}
					<Copy class="size-5" aria-hidden="true" />
					{m.invite_copy()}
				{/if}
			</button>
			{#if canShare}
				<button type="button" class="btn-quiet border border-line" onclick={share}>
					<Share class="size-5" aria-hidden="true" />
					{m.invite_share()}
				</button>
			{/if}
		</div>
		<!-- Read out once copying worked, without moving focus. -->
		<p class="sr-only" aria-live="polite">{copied ? m.invite_copied() : ''}</p>

		{#if error}
			<p role="alert" class="rounded-lg border border-danger/40 px-4 py-3 text-danger">{error}</p>
		{/if}

		<figure class="flex flex-col items-center gap-2">
			<QrCode text={link} label={m.invite_qr_label()} />
			<figcaption class="text-sm text-muted">{m.invite_qr_hint()}</figcaption>
		</figure>
	</div>
{/if}
