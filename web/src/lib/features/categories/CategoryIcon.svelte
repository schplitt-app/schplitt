<script lang="ts">
	import Receipt from '@lucide/svelte/icons/receipt';

	import { BUILT_IN_ICONS, CATEGORY_ICONS, iconKey } from './category-icons.js';
	import { categoryKey, type Category } from './categories.js';

	let { category, class: className = 'size-5' }: { category?: Category; class?: string } = $props();

	const key = $derived(category ? categoryKey(category) : null);
	// Built-in ones by their key, own ones as chosen, expenses without one a receipt.
	const Icon = $derived(
		key
			? CATEGORY_ICONS[BUILT_IN_ICONS[key]].icon
			: category
				? CATEGORY_ICONS[iconKey(category.icon)].icon
				: Receipt
	);
</script>

<Icon class={className} aria-hidden="true" />
