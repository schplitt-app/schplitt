<script lang="ts">
	let { failed, text }: { failed: boolean; text: string } = $props();
</script>

<!-- How the change at the provider went. -->
<p
	role={failed ? 'alert' : 'status'}
	class={[
		'mt-4 rounded-lg border px-4 py-3',
		failed ? 'border-danger/40 text-danger' : 'border-line'
	]}
>
	{text}
</p>
