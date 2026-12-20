<script lang="ts">
	import { page } from '$app/state';
	import { m } from '#lib/paraglide/messages.js';

	import CredentialList from './CredentialList.svelte';
	import LinkedAccounts from './LinkedAccounts.svelte';
	import Passkeys from './Passkeys.svelte';
	import {
		actionResult,
		type ActionResult,
		ADD_TOTP_URL,
		CHANGE_EMAIL_URL,
		CHANGE_PASSWORD_URL,
		deleteTotpUrl,
		type LinkedAccount,
		type Passkey,
		type SecurityOptions,
		type SignInMethods
	} from './security.js';
	import SecurityResult from './SecurityResult.svelte';

	let {
		options,
		email,
		passkeys,
		methods,
		linkedAccounts
	}: {
		options: SecurityOptions;
		/** The user's address, if the provider confirmed one. */
		email: string | null;
		passkeys: Promise<Passkey[] | null>;
		/** `null` if the server cannot tell. */
		methods: Promise<SignInMethods | null>;
		/** `null` if the server cannot tell. */
		linkedAccounts: Promise<LinkedAccount[] | null>;
	} = $props();

	const result = $derived(actionResult(page.url.searchParams));

	const done = {
		'change-password': m.security_password_changed,
		'change-email': m.security_email_changed,
		'add-totp': m.security_totp_added,
		'delete-totp': m.security_totp_deleted,
		'link-account': m.security_link_done,
		'unlink-account': m.security_unlink_done
	};
	function resultText({ action, result }: ActionResult): string {
		switch (result) {
			case 'done':
				return done[action]();
			case 'cancelled':
				return m.security_cancelled();
			case 'failed':
				return action === 'link-account' ? m.security_link_failed() : m.security_failed();
			case 'last_sign_in_method':
				return m.security_linked_only();
			case 'other_account':
				// The server unlinks only the user's own.
				return action === 'unlink-account'
					? m.security_other_account_nothing()
					: m.security_other_account();
		}
	}
</script>

{#if result}
	<SecurityResult
		failed={result.result !== 'done' && result.result !== 'cancelled'}
		text={resultText(result)}
	/>
{/if}

<!-- Full page loads: the server and the identity provider handle these
     links, so resolve() for app routes does not apply. -->
<!-- eslint-disable svelte/no-navigation-without-resolve -->
<div class="flex flex-col gap-8 [&_h3]:text-lg [&_h3]:font-bold" class:mt-6={result}>
	{#if options.password}
		<section>
			<h3>{m.security_password()}</h3>
			<p class="mt-1 max-w-prose text-muted">{m.security_password_hint()}</p>
			<a href={CHANGE_PASSWORD_URL} data-sveltekit-reload class="btn-quiet mt-4">
				{#await methods}
					{m.security_password_change()}
				{:then known}
					{known?.hasPassword === false ? m.security_password_set() : m.security_password_change()}
				{/await}
			</a>
		</section>
	{/if}

	{#if options.passkeys}
		<section>
			<h3>{m.passkey_title()}</h3>
			<Passkeys {options} {passkeys} />
		</section>
	{/if}

	{#if options.totp}
		<section>
			<h3>{m.security_totp()}</h3>
			<p class="mt-1 max-w-prose text-muted">{m.security_totp_hint()}</p>
			{#await methods then known}
				<CredentialList
					credentials={known?.totpApps ?? []}
					unnamed={m.security_totp_unnamed()}
					deleteUrl={deleteTotpUrl}
				/>
				{#if known === null}
					<p class="mt-4 max-w-prose">
						{m.security_totp_unknown()}
						{#if options.credentialsUrl}
							<a href={options.credentialsUrl} rel="external" class="underline"
								>{m.security_totp_manage()}</a
							>
						{/if}
					</p>
				{/if}
			{/await}
			<a href={ADD_TOTP_URL} data-sveltekit-reload class="btn-quiet mt-4">{m.security_totp_add()}</a
			>
		</section>
	{/if}

	{#await linkedAccounts then accounts}
		{#if accounts && accounts.length > 0}
			<section>
				<h3>{m.security_linked_title()}</h3>
				<LinkedAccounts {accounts} />
			</section>
		{/if}
	{/await}

	{#if options.email}
		<section>
			<h3>{m.security_email()}</h3>
			{#if email}<p class="mt-1 font-medium break-words">{email}</p>{/if}
			<p class="mt-1 max-w-prose text-muted">{m.security_email_hint()}</p>
			<a href={CHANGE_EMAIL_URL} data-sveltekit-reload class="btn-quiet mt-4"
				>{m.security_email_change()}</a
			>
		</section>
	{/if}

	{#if options.accountUrl}
		<section>
			<p class="max-w-prose text-muted">{m.security_account_hint()}</p>
			<a href={options.accountUrl} rel="external" class="btn-quiet mt-4">{m.security_account()}</a>
		</section>
	{/if}
</div>
<!-- eslint-enable svelte/no-navigation-without-resolve -->
