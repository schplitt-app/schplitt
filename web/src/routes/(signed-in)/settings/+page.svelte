<script lang="ts">
	import { invalidate } from '$app/navigation';
	import { page } from '$app/state';
	import Bot from '@lucide/svelte/icons/bot';
	import Info from '@lucide/svelte/icons/info';
	import KeyRound from '@lucide/svelte/icons/key-round';
	import Landmark from '@lucide/svelte/icons/landmark';
	import LogOut from '@lucide/svelte/icons/log-out';
	import Palette from '@lucide/svelte/icons/palette';
	import User from '@lucide/svelte/icons/user';

	import About from '#lib/features/about/About.svelte';
	import { WEB_VERSION } from '#lib/features/about/about.js';
	import { accessLabel } from '#lib/features/ai-apps/ai-access.js';
	import AgentSettingsForm from '#lib/features/ai-apps/AgentSettingsForm.svelte';
	import ConnectAiApp from '#lib/features/ai-apps/ConnectAiApp.svelte';
	import { accent } from '#lib/features/appearance/accent.svelte.js';
	import DeviceSettings from '#lib/features/appearance/DeviceSettings.svelte';
	import { accentLabels, languageLabel, themeLabels } from '#lib/features/appearance/labels.js';
	import { storedLanguage } from '#lib/features/appearance/language.js';
	import { theme } from '#lib/features/appearance/theme.svelte.js';
	import PaymentDetailsForm from '#lib/features/payee/PaymentDetailsForm.svelte';
	import { NO_PAYMENT_DETAILS } from '#lib/features/payee/payee.js';
	import DeleteAccount from '#lib/features/profile/DeleteAccount.svelte';
	import ProfileForm from '#lib/features/profile/ProfileForm.svelte';
	import Security from '#lib/features/security/Security.svelte';
	import { actionResult, passkeyResult } from '#lib/features/security/security.js';
	import { LOGOUT_ACTION } from '#lib/features/session/current-user.js';
	import { OpenTopic } from '#lib/features/settings/open-topic.svelte.js';
	import SettingsCard from '#lib/features/settings/SettingsCard.svelte';
	import SettingsLayout, { type Topic } from '#lib/features/settings/SettingsLayout.svelte';
	import { m } from '#lib/paraglide/messages.js';

	import type { PageProps } from './$types';

	let { data }: PageProps = $props();

	const open = new OpenTopic(() => {
		// Back from the identity provider, the server adds how it went.
		const query = page.url.searchParams;
		if (passkeyResult(query) || actionResult(query)) return 'security';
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
		open.saved();
	}

	const topics = $derived.by(() => {
		const list: Topic[] = [];
		if (data.user) {
			list.push(
				{
					id: 'profile',
					icon: User,
					title: m.profile_title(),
					summary: `${data.user.displayName} · ${data.user.defaultCurrency}`,
					content: profile
				},
				{
					id: 'payment-details',
					icon: Landmark,
					title: m.payee_title(),
					summary: payeeSummary,
					description: m.payee_hint(),
					content: paymentDetails
				}
			);
		}
		list.push({
			id: 'appearance',
			icon: Palette,
			title: m.menu_appearance(),
			summary: [
				themeLabels[theme.current](),
				accentLabels[accent.current](),
				languageLabel(storedLanguage())
			].join(' · '),
			description: m.device_hint(),
			content: appearance
		});
		if (data.user && data.security) {
			list.push({
				id: 'security',
				icon: KeyRound,
				title: m.security_title(),
				summary: m.security_summary(),
				content: security
			});
		}
		if (data.user && data.agentEndpoint) {
			list.push({
				id: 'ai-apps',
				icon: Bot,
				title: m.ai_apps_title(),
				summary: aiSummary,
				description: m.ai_apps_hint(),
				content: aiApps
			});
		}
		list.push({
			id: 'about',
			icon: Info,
			title: m.about_title(),
			summary: WEB_VERSION,
			content: about
		});
		return list;
	});
</script>

<svelte:head>
	<title>{m.menu_settings()} – {m.app_name()}</title>
</svelte:head>

<h1 class="text-3xl font-bold">{m.menu_settings()}</h1>

{#snippet profile()}
	{#if data.user}
		{@const user = data.user}
		<ProfileForm
			{user}
			currencies={data.currencies}
			onsaved={saved}
			oncancel={() => open.close()}
		/>
	{/if}
{/snippet}

{#snippet paymentDetails()}
	<PaymentDetailsForm {details} onsaved={saved} oncancel={() => open.close()} />
{/snippet}

{#snippet appearance()}
	<DeviceSettings />
{/snippet}

{#snippet security()}
	{#if data.security}
		<Security
			options={data.security}
			email={data.user?.email ?? null}
			passkeys={data.passkeys}
			methods={data.signInMethods}
			linkedAccounts={data.linkedAccounts}
		/>
	{/if}
{/snippet}

{#snippet aiApps()}
	{#if data.agentEndpoint}
		<ConnectAiApp endpoint={data.agentEndpoint} />
	{/if}
	{#if agentSettings}
		<div class="mt-8">
			<AgentSettingsForm bind:settings={agentSettings} />
		</div>
	{/if}
{/snippet}

{#snippet about()}
	<About serverVersion={data.serverVersion} legalLinks={data.legalLinks} />
{/snippet}

{#snippet actions()}
	<li>
		<SettingsCard icon={LogOut} title={m.sign_out()} onclick={() => logoutForm?.requestSubmit()} />
	</li>
	<li><DeleteAccount /></li>
{/snippet}

{#if data.user}
	<!-- A form post sends the Origin header the server checks (ADR 0002). -->
	<form method="post" action={LOGOUT_ACTION} bind:this={logoutForm} hidden></form>
{/if}
<SettingsLayout {topics} {open} actions={data.user ? actions : undefined} />
