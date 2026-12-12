-- Whether AI agents may see a group (ADR 0012): the MCP endpoint and the
-- app actions of system assistants such as Gemini or Siri leave out
-- groups whose owners turned this off. It counts for everyone, owners
-- too. On by default, as the other permissions are.

ALTER TABLE groups
    ADD COLUMN ai_agents_allowed boolean NOT NULL DEFAULT true;

-- The activity log keeps the setting with the group's other settings. It
-- names it only when off, so the snapshots of existing groups stay as
-- they were and the next save of such a group is no news.
CREATE OR REPLACE FUNCTION group_snapshot(group_id uuid) RETURNS jsonb
LANGUAGE sql STABLE AS $$
    SELECT jsonb_build_object(
        'name', g.name,
        'base_currency', g.base_currency,
        'members_can_invite', g.members_can_invite,
        'members_can_manage_members', g.members_can_manage_members,
        'members_can_edit_all_entries', g.members_can_edit_all_entries)
        || CASE WHEN g.ai_agents_allowed THEN '{}'::jsonb
                ELSE jsonb_build_object('ai_agents_allowed', false) END
    FROM groups g WHERE g.id = group_snapshot.group_id
$$;
