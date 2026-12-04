<script lang="ts">
	import { encode } from 'uqr';

	let { text, label }: { text: string; label: string } = $props();

	// One path of unit squares, drawn by Svelte instead of an SVG string.
	const qr = $derived(encode(text, { ecc: 'M', border: 2 }));
	const path = $derived(
		qr.data.flatMap((row, y) => row.map((dark, x) => (dark ? `M${x},${y}h1v1h-1z` : ''))).join('')
	);
</script>

<!-- Dark on light in every theme: not every scanner reads inverted codes.
     The light scheme resolves the colour tokens to their light values. -->
<svg
	role="img"
	aria-label={label}
	viewBox="0 0 {qr.size} {qr.size}"
	shape-rendering="crispEdges"
	class="aspect-square w-full max-w-56 rounded-lg bg-surface text-ink [color-scheme:light]"
>
	<path d={path} fill="currentColor" />
</svg>
