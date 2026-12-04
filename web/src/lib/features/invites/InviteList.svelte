<script lang="ts">
	import { canRevoke, type Access } from '#lib/features/groups/access.js';
	import { memberName, type Group } from '#lib/features/groups/groups.js';
	import { m } from '#lib/paraglide/messages.js';
	import { getLocale } from '#lib/paraglide/runtime.js';

	import { expiresIn, type Invite } from './invites.js';

	let {
		group,
		access,
		invites,
		onrevoke
	}: {
		group: Group;
		access: Access;
		invites: Invite[];
		/** Revokes the invite; a thrown error is shown above the list. */
		onrevoke: (invite: Invite) => Promise<void>;
	} = $props();

	const locale = getLocale();
	const relative = new Intl.RelativeTimeFormat(locale, { numeric: 'always' });
	let revoking: string | null = $state(null);

	function expires(invite: Invite): string {
		const { value, unit } = expiresIn(invite.expiresAt, new Date());
		return m.invite_expires({ when: relative.format(value, unit) });
	}

	async function revoke(invite: Invite) {
		revoking = invite.id;
		try {
			await onrevoke(invite);
		} finally {
			revoking = null;
		}
	}
</script>

<ul class="divide-y divide-line border-y border-line">
	{#each invites as invite (invite.id)}
		<li class="flex min-h-14 flex-wrap items-center gap-x-4 gap-y-1 py-2">
			<div class="min-w-0 flex-1">
				<p class="font-semibold">
					{invite.placeholderId
						? m.invite_personal_for({ name: memberName(group, invite.placeholderId) })
						: m.invite_general()}
				</p>
				<p class="text-sm text-muted">
					{m.invite_created_by({ name: memberName(group, invite.createdBy) })} · {expires(invite)} ·
					{invite.maxUses === null
						? m.invite_uses({ uses: invite.uses })
						: m.invite_uses_of({ uses: invite.uses, max: invite.maxUses })}
				</p>
			</div>
			{#if canRevoke(access, group, invite)}
				<button
					type="button"
					class="btn-quiet text-danger"
					disabled={revoking === invite.id}
					onclick={() => revoke(invite)}
				>
					{m.invite_revoke()}
				</button>
			{/if}
		</li>
	{/each}
</ul>
