<script lang="ts">
	import { page } from '$app/state';

	import ErrorNotice from '#lib/features/shell/ErrorNotice.svelte';
</script>

<ErrorNotice status={page.status} message={page.error?.message} />
