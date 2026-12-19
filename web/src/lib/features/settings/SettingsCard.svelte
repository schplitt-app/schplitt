<script lang="ts">
	import ChevronRight from '@lucide/svelte/icons/chevron-right';
	import type { Component } from 'svelte';

	let {
		icon: Icon,
		title,
		summary,
		href,
		modal = false,
		current = false,
		danger = false,
		onclick
	}: {
		icon: Component<{ class?: string; 'aria-hidden'?: 'true' }>;
		title: string;
		/** What is set now, or what the card is for. */
		summary?: string;
		/** The address of the topic it opens; without, the card is a button. */
		href?: string;
		/** The topic opens in a modal. */
		modal?: boolean;
		/** The topic is the one shown next to the cards. */
		current?: boolean;
		danger?: boolean;
		onclick?: (event: MouseEvent) => void;
	} = $props();

	const id = $props.id();
	const look =
		'flex h-full min-h-18 w-full cursor-pointer items-center gap-4 rounded-2xl border px-4 py-3 text-left hover:bg-sunken';
	const colours = $derived(current ? 'border-accent bg-sunken' : 'border-line bg-surface');
</script>

{#snippet content()}
	<span
		class={[
			'grid size-10 shrink-0 place-items-center rounded-full',
			danger ? 'bg-sunken text-danger' : 'bg-accent-soft text-accent'
		]}
	>
		<Icon class="size-5" aria-hidden="true" />
	</span>
	<span class="min-w-0 flex-1">
		<span id="{id}-title" class={['block font-semibold', danger && 'text-danger']}>{title}</span>
		{#if summary}
			<span id="{id}-summary" class="block text-sm break-words text-muted">{summary}</span>
		{/if}
	</span>
	{#if modal}
		<ChevronRight class="size-5 shrink-0 text-muted" aria-hidden="true" />
	{/if}
{/snippet}

{#if href}
	<!-- An address of this page, so there is no route to resolve. -->
	<!-- eslint-disable svelte/no-navigation-without-resolve -->
	<a
		{href}
		{onclick}
		class={[look, colours]}
		aria-haspopup={modal ? 'dialog' : undefined}
		aria-current={current ? 'true' : undefined}
		aria-labelledby="{id}-title"
		aria-describedby={summary ? `${id}-summary` : undefined}>{@render content()}</a
	>
	<!-- eslint-enable svelte/no-navigation-without-resolve -->
{:else}
	<button
		type="button"
		{onclick}
		class={[look, colours]}
		aria-labelledby="{id}-title"
		aria-describedby={summary ? `${id}-summary` : undefined}>{@render content()}</button
	>
{/if}
