<script lang="ts">
	import { MARK_FULL, MARK_SHARE, MARK_SHARE_OPACITY } from './mark.js';

	// Schplitt's mark (docs/brand/README.md) in the current colour; give it
	// text-accent to show it in the primary colour. Decorative: the name
	// beside it says what it is.
	let { class: className = 'size-8' }: { class?: string } = $props();
</script>

<svg viewBox="0 0 64 64" class={className} aria-hidden="true">
	<path fill="currentColor" fill-rule="evenodd" d={MARK_FULL} />
	<path fill="currentColor" fill-rule="evenodd" fill-opacity={MARK_SHARE_OPACITY} d={MARK_SHARE} />
</svg>
