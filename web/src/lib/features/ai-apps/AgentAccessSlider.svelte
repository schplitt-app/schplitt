<script lang="ts">
	import { m } from '#lib/paraglide/messages.js';

	import { accessLabel, accessLevels, type AgentAccess } from './ai-access.js';

	let {
		id,
		label,
		hint,
		value = $bindable(),
		disabled = false,
		onchange
	}: {
		id: string;
		label: string;
		hint: string;
		value: AgentAccess;
		disabled?: boolean;
		/** Once the user lets go, not while dragging. */
		onchange?: (value: AgentAccess) => void;
	} = $props();

	const index = $derived(accessLevels.indexOf(value));
</script>

<!-- How far AI agents may go (ADR 0012), from nothing to changing others' entries. -->
<div class="flex flex-col gap-1.5">
	<label for={id} class="font-semibold">{label}</label>
	<p class="font-semibold text-accent" aria-hidden="true">{accessLabel(value)}</p>
	<input
		{id}
		type="range"
		class="w-full accent-accent"
		min="0"
		max={accessLevels.length - 1}
		step="1"
		value={index}
		{disabled}
		aria-valuetext={accessLabel(value)}
		aria-describedby="{id}-hint"
		oninput={(event) => (value = accessLevels[Number(event.currentTarget.value)])}
		onchange={() => onchange?.(value)}
	/>
	<div class="flex justify-between gap-4 text-sm text-muted" aria-hidden="true">
		<span>{m.ai_access_none()}</span>
		<span class="text-end">{m.ai_access_edit_all()}</span>
	</div>
	<p id="{id}-hint" class="max-w-prose text-sm text-muted">{hint}</p>
</div>
