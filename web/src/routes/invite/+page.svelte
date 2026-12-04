<script lang="ts">
	import { onMount, untrack } from 'svelte';
	import { goto } from '$app/navigation';
	import { resolve } from '$app/paths';
	import { page } from '$app/state';

	import { ApiError } from '#lib/api/client.js';
	import { errorMessage } from '#lib/api/error-message.js';
	import Mark from '#lib/features/brand/Mark.svelte';
	import {
		acceptInvite,
		appInviteLink,
		forgetPendingToken,
		formatExpiry,
		keepPendingToken,
		pendingToken,
		previewInvite,
		tokenFromHash,
		type InvitePreview
	} from '#lib/features/invites/invites.js';
	import { loginUrl } from '#lib/features/session/current-user.js';
	import TopBar from '#lib/features/shell/TopBar.svelte';
	import { m } from '#lib/paraglide/messages.js';
	import { getLocale } from '#lib/paraglide/runtime.js';

	import type { PageProps } from './$types';

	let { data }: PageProps = $props();

	type State =
		| { status: 'loading' }
		| { status: 'missing' }
		| { status: 'invalid' }
		/** A personal invite for someone who is or was a member (409 `already_member`). */
		| { status: 'refused' }
		| { status: 'failed'; token: string; message: string }
		| { status: 'ready'; token: string; preview: InvitePreview };

	let current: State = $state({ status: 'loading' });
	let joining = $state(false);
	let joinError: string | null = $state(null);
	/** Counts previews, so an older answer cannot replace a newer link's. */
	let asked = 0;

	function hasCode(cause: unknown, code: string): boolean {
		return cause instanceof ApiError && cause.code === code;
	}

	async function load(token: string) {
		const ask = ++asked;
		current = { status: 'loading' };
		joinError = null;
		let next: State;
		try {
			next = { status: 'ready', token, preview: await previewInvite(token) };
		} catch (cause) {
			if (hasCode(cause, 'invalid_invite')) {
				forgetPendingToken();
				next = { status: 'invalid' };
			} else {
				next = { status: 'failed', token, message: errorMessage(cause) };
			}
		}
		if (ask === asked) current = next;
	}

	// A link opened here, also later in the same tab by changing only the
	// part after "#". The token waits in the tab while the user signs in
	// (see invites.ts) and leaves the address bar, so it stays out of the
	// browser history.
	$effect(() => {
		const fromLink = tokenFromHash(page.url.hash);
		if (!fromLink) return;
		untrack(() => {
			keepPendingToken(fromLink);
			load(fromLink);
			goto(resolve('/invite'), { replace: true, shallow: true });
		});
	});

	// Back from signing in, the link's token is the one that waited.
	onMount(() => {
		if (tokenFromHash(page.url.hash)) return;
		const token = pendingToken();
		if (token) {
			load(token);
		} else {
			current = { status: 'missing' };
		}
	});

	async function join(token: string) {
		joining = true;
		joinError = null;
		try {
			const joined = await acceptInvite(token);
			forgetPendingToken();
			await goto(resolve('/(signed-in)/groups/[groupId]', { groupId: joined.groupId }));
		} catch (cause) {
			if (hasCode(cause, 'invalid_invite')) {
				forgetPendingToken();
				current = { status: 'invalid' };
			} else if (hasCode(cause, 'already_member')) {
				forgetPendingToken();
				current = { status: 'refused' };
			} else {
				joinError = errorMessage(cause);
			}
		} finally {
			joining = false;
		}
	}
</script>

<svelte:head>
	<title>{m.invite_page_title()} – {m.app_name()}</title>
</svelte:head>

{#if data.user}
	<TopBar user={data.user} />
{/if}

<main class="mx-auto flex max-w-xl flex-col gap-6 px-6 py-16">
	{#if !data.user}
		<p class="flex items-center gap-3 text-4xl font-extrabold tracking-tight [font-stretch:75%]">
			<Mark class="size-11 shrink-0 text-accent" />
			{m.app_name()}
		</p>
	{/if}

	{#if current.status === 'loading'}
		<p class="text-lg text-muted" aria-live="polite">{m.loading()}</p>
	{:else if current.status === 'missing' || current.status === 'invalid' || current.status === 'refused'}
		<h1 class="text-3xl font-bold">
			{current.status === 'refused' ? m.invite_refused_title() : m.invite_invalid_title()}
		</h1>
		<p class="max-w-prose text-lg text-muted">
			{current.status === 'missing'
				? m.invite_missing()
				: current.status === 'invalid'
					? m.invite_invalid()
					: m.invite_already_member()}
		</p>
		<a href={resolve('/(signed-in)')} class="btn-quiet self-start border border-line"
			>{m.error_back_home()}</a
		>
	{:else if current.status === 'failed'}
		{@const { token, message } = current}
		<p role="alert" class="rounded-lg border border-danger/40 px-4 py-3 text-danger">
			{message}
		</p>
		<button type="button" class="btn-primary self-start" onclick={() => load(token)}>
			{m.try_again()}
		</button>
	{:else}
		{@const { preview, token } = current}
		<div>
			<p class="text-lg text-muted">{m.invite_from({ name: preview.invitedBy })}</p>
			<h1
				class="mt-2 text-5xl leading-none font-extrabold tracking-tight break-words [font-stretch:75%]"
			>
				{preview.groupName}
			</h1>
			<p class="mt-3 text-muted">
				{m.invite_member_count({ count: preview.memberCount })} · {m.invite_valid_until({
					date: formatExpiry(preview.expiresAt, getLocale())
				})}
			</p>
		</div>

		{#if preview.placeholderName}
			<p class="rounded-lg bg-sunken px-4 py-3">
				{m.invite_as_placeholder({ name: preview.placeholderName })}
			</p>
		{/if}

		{#if joinError}
			<p role="alert" class="rounded-lg border border-danger/40 px-4 py-3 text-danger">
				{joinError}
			</p>
		{/if}

		{#if data.user}
			<button
				type="button"
				class="btn-primary self-start px-8 text-lg"
				disabled={joining}
				onclick={() => join(token)}
			>
				{m.invite_join()}
			</button>
		{:else}
			<p class="max-w-prose text-muted">{m.invite_sign_in_hint()}</p>
			<!-- A full page load: the server handles this path (see SignIn.svelte). -->
			<!-- eslint-disable svelte/no-navigation-without-resolve -->
			<a
				href={loginUrl(resolve('/invite'))}
				data-sveltekit-reload
				class="btn-primary self-start px-8 text-lg">{m.invite_sign_in()}</a
			>
			<!-- eslint-enable svelte/no-navigation-without-resolve -->
		{/if}

		<div class="flex flex-col gap-3 border-t border-line pt-6">
			<p class="max-w-prose text-muted">{m.invite_app_hint()}</p>
			<!-- Opens the app if it is installed; the browser does nothing otherwise. -->
			<!-- eslint-disable svelte/no-navigation-without-resolve -->
			<a
				href={appInviteLink(page.url.origin, token)}
				class="btn-quiet self-start border border-line">{m.invite_open_app()}</a
			>
			<!-- eslint-enable svelte/no-navigation-without-resolve -->
		</div>
	{/if}
</main>
