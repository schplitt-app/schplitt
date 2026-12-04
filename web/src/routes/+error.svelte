<script lang="ts">
	import { page } from '$app/state';

	import ErrorNotice from '#lib/features/shell/ErrorNotice.svelte';
</script>

<main class="mx-auto max-w-3xl px-4 pt-16 sm:px-6">
	<ErrorNotice status={page.status} message={page.error?.message} />
</main>
