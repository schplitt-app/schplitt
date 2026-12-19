<script lang="ts">
	import { invalidate } from '$app/navigation';

	import AgentSettingsForm from '#lib/features/ai-apps/AgentSettingsForm.svelte';
	import ConnectAiApp from '#lib/features/ai-apps/ConnectAiApp.svelte';
	import DeviceSettings from '#lib/features/appearance/DeviceSettings.svelte';
	import LegalLinks from '#lib/features/legal/LegalLinks.svelte';
	import Passkeys from '#lib/features/passkeys/Passkeys.svelte';
	import PaymentDetailsForm from '#lib/features/payee/PaymentDetailsForm.svelte';
	import { NO_PAYMENT_DETAILS } from '#lib/features/payee/payee.js';
	import DeleteAccount from '#lib/features/profile/DeleteAccount.svelte';
	import ProfileForm from '#lib/features/profile/ProfileForm.svelte';
	import { m } from '#lib/paraglide/messages.js';

	import type { PageProps } from './$types';

	let { data }: PageProps = $props();
</script>

<svelte:head>
	<title>{m.menu_settings()} – {m.app_name()}</title>
</svelte:head>

<h1 class="text-3xl font-bold">{m.menu_settings()}</h1>

{#if data.user}
	<section class="mt-8" aria-labelledby="profile-title">
		<h2 id="profile-title" class="text-xl font-bold">{m.profile_title()}</h2>
		<div class="mt-4">
			<ProfileForm
				user={data.user}
				currencies={data.currencies}
				onsaved={() => invalidate('app:session')}
			/>
		</div>
	</section>
{/if}

{#if data.user}
	<section class="mt-12 border-t border-line pt-8" aria-labelledby="payee-title">
		<h2 id="payee-title" class="text-xl font-bold">{m.payee_title()}</h2>
		<p class="mt-1 max-w-prose text-muted">{m.payee_hint()}</p>
		<div class="mt-6">
			<PaymentDetailsForm
				details={data.user.paymentDetails ?? NO_PAYMENT_DETAILS}
				onsaved={() => invalidate('app:session')}
			/>
		</div>
	</section>
{/if}

{#if data.user && data.agentEndpoint}
	<section class="mt-12 border-t border-line pt-8" aria-labelledby="ai-apps-title">
		<h2 id="ai-apps-title" class="text-xl font-bold">{m.ai_apps_title()}</h2>
		<p class="mt-1 max-w-prose text-muted">{m.ai_apps_hint()}</p>
		<div class="mt-6">
			<ConnectAiApp endpoint={data.agentEndpoint} />
		</div>
		{#if data.agentSettings}
			<div class="mt-8">
				<AgentSettingsForm settings={data.agentSettings} />
			</div>
		{/if}
	</section>
{/if}

{#if data.user && data.passkeys}
	<section class="mt-12 border-t border-line pt-8" aria-labelledby="passkeys-title">
		<h2 id="passkeys-title" class="text-xl font-bold">{m.passkey_title()}</h2>
		<div class="mt-1">
			<Passkeys options={data.passkeys} passkeys={data.passkeyList} />
		</div>
	</section>
{/if}

<section class="mt-12 border-t border-line pt-8" aria-labelledby="device-title">
	<h2 id="device-title" class="text-xl font-bold">{m.device_title()}</h2>
	<p class="mt-1 max-w-prose text-muted">{m.device_hint()}</p>
	<div class="mt-6">
		<DeviceSettings />
	</div>
</section>

{#if data.user}
	<section class="mt-12 border-t border-line pt-8" aria-labelledby="account-title">
		<h2 id="account-title" class="text-xl font-bold">{m.account_title()}</h2>
		<div class="mt-2">
			<DeleteAccount />
		</div>
	</section>
{/if}

<LegalLinks links={data.legalLinks} class="mt-12 border-t border-line pt-8" />
