<script lang="ts">
	import { invalidate } from '$app/navigation';
	import { page } from '$app/state';
	import Bot from '@lucide/svelte/icons/bot';
	import KeyRound from '@lucide/svelte/icons/key-round';
	import Landmark from '@lucide/svelte/icons/landmark';
	import LogOut from '@lucide/svelte/icons/log-out';
	import Palette from '@lucide/svelte/icons/palette';
	import User from '@lucide/svelte/icons/user';

	import { accessLabel } from '#lib/features/ai-apps/ai-access.js';
	import AgentSettingsForm from '#lib/features/ai-apps/AgentSettingsForm.svelte';
	import ConnectAiApp from '#lib/features/ai-apps/ConnectAiApp.svelte';
	import { accent } from '#lib/features/appearance/accent.svelte.js';
	import DeviceSettings from '#lib/features/appearance/DeviceSettings.svelte';
	import { accentLabels, languageLabel, themeLabels } from '#lib/features/appearance/labels.js';
	import { storedLanguage } from '#lib/features/appearance/language.js';
	import { theme } from '#lib/features/appearance/theme.svelte.js';
	import LegalLinks from '#lib/features/legal/LegalLinks.svelte';
	import Passkeys from '#lib/features/passkeys/Passkeys.svelte';
	import { passkeyResult } from '#lib/features/passkeys/passkeys.js';
	import PaymentDetailsForm from '#lib/features/payee/PaymentDetailsForm.svelte';
	import { NO_PAYMENT_DETAILS } from '#lib/features/payee/payee.js';
	import DeleteAccount from '#lib/features/profile/DeleteAccount.svelte';
	import ProfileForm from '#lib/features/profile/ProfileForm.svelte';
	import { LOGOUT_ACTION } from '#lib/features/session/current-user.js';
	import { SettingsModal } from '#lib/features/settings/settings-modal.svelte.js';
	import SettingsCard from '#lib/features/settings/SettingsCard.svelte';
	import SettingsTopic from '#lib/features/settings/SettingsTopic.svelte';
	import { m } from '#lib/paraglide/messages.js';

	import type { PageProps } from './$types';

	let { data }: PageProps = $props();

	const modal = new SettingsModal(() => {
		// Back from the identity provider, the server adds how it went and
		// the hash `#passkeys-title`.
		if (passkeyResult(page.url.searchParams)) return 'passkeys';
		return page.url.hash.slice(1) || null;
	});

	let logoutForm: HTMLFormElement | undefined = $state();
	/** The form keeps it up to date while it is open. */
	let agentSettings = $derived(data.agentSettings);

	const details = $derived(data.user?.paymentDetails ?? NO_PAYMENT_DETAILS);
	const payeeSummary = $derived(
		[
			details.paypalMe && 'PayPal.Me',
			details.iban && m.payee_iban(),
			details.wero && m.payee_wero()
		]
			.filter(Boolean)
			.join(' · ') || m.payee_none()
	);
	const aiSummary = $derived.by(() => {
		if (!agentSettings) return undefined;
		const count = agentSettings.apps.filter((app) => app.status === 'pending').length;
		return count > 0 ? m.ai_apps_summary_pending({ count }) : accessLabel(agentSettings.access);
	});

	async function saved() {
		await invalidate('app:session');
		modal.close();
	}
</script>

<svelte:head>
	<title>{m.menu_settings()} – {m.app_name()}</title>
</svelte:head>

<h1 class="text-3xl font-bold">{m.menu_settings()}</h1>

<ul class="mt-8 grid max-w-3xl gap-3 sm:grid-cols-2">
	{#if data.user}
		{@const user = data.user}
		<li>
			<SettingsTopic
				id="profile"
				{modal}
				icon={User}
				title={m.profile_title()}
				summary="{user.displayName} · {user.defaultCurrency}"
			>
				<ProfileForm
					{user}
					currencies={data.currencies}
					onsaved={saved}
					oncancel={() => modal.close()}
				/>
			</SettingsTopic>
		</li>
		<li>
			<SettingsTopic
				id="payment-details"
				{modal}
				icon={Landmark}
				title={m.payee_title()}
				summary={payeeSummary}
				description={m.payee_hint()}
			>
				<PaymentDetailsForm {details} onsaved={saved} oncancel={() => modal.close()} />
			</SettingsTopic>
		</li>
	{/if}
	<li>
		<SettingsTopic
			id="appearance"
			{modal}
			icon={Palette}
			title={m.menu_appearance()}
			summary="{themeLabels[theme.current]()} · {accentLabels[accent.current]()} · {languageLabel(
				storedLanguage()
			)}"
			description={m.device_hint()}
		>
			<DeviceSettings />
		</SettingsTopic>
	</li>
	{#if data.user && data.passkeys}
		{@const options = data.passkeys}
		<li>
			<SettingsTopic
				id="passkeys"
				{modal}
				icon={KeyRound}
				title={m.passkey_title()}
				summary={m.passkey_summary()}
			>
				<Passkeys {options} passkeys={data.passkeyList} />
			</SettingsTopic>
		</li>
	{/if}
	{#if data.user && data.agentEndpoint}
		{@const endpoint = data.agentEndpoint}
		<li>
			<SettingsTopic
				id="ai-apps"
				{modal}
				icon={Bot}
				title={m.ai_apps_title()}
				summary={aiSummary}
				description={m.ai_apps_hint()}
			>
				<ConnectAiApp {endpoint} />
				{#if agentSettings}
					<div class="mt-8">
						<AgentSettingsForm bind:settings={agentSettings} />
					</div>
				{/if}
			</SettingsTopic>
		</li>
	{/if}
</ul>

{#if data.user}
	<!-- A form post sends the Origin header the server checks (ADR 0002). -->
	<form method="post" action={LOGOUT_ACTION} bind:this={logoutForm} hidden></form>
	<ul class="mt-8 grid max-w-3xl gap-3 border-t border-line pt-8 sm:grid-cols-2">
		<li>
			<SettingsCard
				icon={LogOut}
				title={m.sign_out()}
				onclick={() => logoutForm?.requestSubmit()}
			/>
		</li>
		<li><DeleteAccount /></li>
	</ul>
{/if}

<LegalLinks links={data.legalLinks} class="mt-12 border-t border-line pt-8" />
