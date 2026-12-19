<script lang="ts" module>
	import type { ComponentProps, Snippet } from 'svelte';

	import SettingsCard from './SettingsCard.svelte';

	export interface Topic {
		/** The hash that opens the topic. */
		id: string;
		icon: ComponentProps<typeof SettingsCard>['icon'];
		title: string;
		summary?: string;
		description?: string;
		/** The settings, created each time the topic opens. */
		content: Snippet;
	}
</script>

<script lang="ts">
	import FormDialog from '#lib/features/shell/FormDialog.svelte';
	import { m } from '#lib/paraglide/messages.js';

	import type { OpenTopic } from './open-topic.svelte.js';

	let {
		topics,
		open,
		actions
	}: {
		topics: Topic[];
		open: OpenTopic;
		/** List items with the cards below the topics, such as signing out. */
		actions?: Snippet;
	} = $props();

	const id = $props.id();

	/** Next to the cards there is always a topic, at first the first one. */
	const beside = $derived(
		open.wide ? (topics.find((topic) => topic.id === open.id) ?? topics[0]) : undefined
	);

	let heading: HTMLElement | undefined = $state();
	// Starting afresh takes away the button that was pressed, and the
	// focus with it.
	let seen = 0;
	$effect(() => {
		if (open.revision === seen) return;
		seen = open.revision;
		heading?.focus();
	});
</script>

<!-- The topics of a settings page as cards. From 1024 px, where the
groups are on the left too, the open one is next to them, below that in a modal. -->
<div
	class="mt-8 max-w-3xl lg:grid lg:max-w-none lg:grid-cols-[clamp(15rem,24vw,20rem)_minmax(0,42rem)] lg:items-start lg:gap-6"
>
	<div>
		<ul class="grid gap-3">
			{#each topics as topic (topic.id)}
				<li>
					<SettingsCard
						icon={topic.icon}
						title={topic.title}
						summary={topic.summary}
						href={open.href(topic.id)}
						modal={!open.wide}
						current={topic === beside}
						onclick={(event) => open.follow(event, topic.id)}
					/>
				</li>
			{/each}
		</ul>
		{#if actions}
			<ul class="mt-8 grid gap-3 border-t border-line pt-8">
				{@render actions()}
			</ul>
		{/if}
	</div>

	{#if beside}
		<section
			class="rounded-2xl border border-line bg-surface p-6"
			aria-labelledby="{id}-title"
			aria-describedby={beside.description ? `${id}-description` : undefined}
		>
			<div class="flex items-baseline justify-between gap-4">
				<h2
					id="{id}-title"
					bind:this={heading}
					tabindex="-1"
					class="text-2xl font-bold outline-none"
				>
					{beside.title}
				</h2>
				<p aria-live="polite" class="text-sm text-muted">
					{open.justSaved ? m.settings_saved() : ''}
				</p>
			</div>
			{#if beside.description}
				<p id="{id}-description" class="mt-1 text-muted">{beside.description}</p>
			{/if}
			{#key `${beside.id} ${open.revision}`}
				<div class="mt-6">
					{@render beside.content()}
				</div>
			{/key}
		</section>
	{/if}
</div>

{#each topics as topic (topic.id)}
	<FormDialog
		bind:open={
			() => !open.wide && open.id === topic.id,
			(shown) => {
				if (!shown && !open.wide) open.close();
			}
		}
		title={topic.title}
		description={topic.description}
	>
		<div class="mt-6">
			{@render topic.content()}
		</div>
	</FormDialog>
{/each}
