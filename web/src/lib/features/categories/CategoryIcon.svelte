<script lang="ts">
	import Bed from '@lucide/svelte/icons/bed';
	import Bus from '@lucide/svelte/icons/bus';
	import Gift from '@lucide/svelte/icons/gift';
	import HeartPulse from '@lucide/svelte/icons/heart-pulse';
	import House from '@lucide/svelte/icons/house';
	import KeyRound from '@lucide/svelte/icons/key-round';
	import Receipt from '@lucide/svelte/icons/receipt';
	import ShoppingBag from '@lucide/svelte/icons/shopping-bag';
	import ShoppingCart from '@lucide/svelte/icons/shopping-cart';
	import Tag from '@lucide/svelte/icons/tag';
	import Ticket from '@lucide/svelte/icons/ticket';
	import Utensils from '@lucide/svelte/icons/utensils';
	import Zap from '@lucide/svelte/icons/zap';

	import { categoryKey, type Category, type CategoryKey } from './categories.js';

	let { category, class: className = 'size-5' }: { category?: Category; class?: string } = $props();

	const ICONS: Record<CategoryKey, typeof Tag> = {
		groceries: ShoppingCart,
		restaurants: Utensils,
		transport: Bus,
		accommodation: Bed,
		activities: Ticket,
		shopping: ShoppingBag,
		household: House,
		rent: KeyRound,
		utilities: Zap,
		health: HeartPulse,
		gifts: Gift,
		other: Tag
	};

	const key = $derived(category ? categoryKey(category) : null);
	// Own categories get a tag, expenses without one a receipt.
	const Icon = $derived(key ? ICONS[key] : category ? Tag : Receipt);
</script>

<Icon class={className} aria-hidden="true" />
