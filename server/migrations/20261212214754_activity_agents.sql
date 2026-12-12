-- Mark changes AI agents made in the activity log (ADR 0012), so members
-- see that an expense came through Claude rather than from the user's
-- own hand.
--
-- * agent says what the change came through: 'app' for an AI app that
--   signed in, 'key' for an agent key; NULL for everything else.
-- * agent_name is the app's name as the user approved it, such as
--   'Claude (claude.ai)', kept as it was, like the snapshots.
-- * The server sets both for the transaction with
--   set_config('schplitt.agent', …, true) and
--   set_config('schplitt.agent_name', …, true); record_activity()
--   writes the rows at commit, still within it, and this trigger copies
--   them in. Rows from other transactions see neither setting.

ALTER TABLE activities
    ADD COLUMN agent text CHECK (agent IN ('app', 'key')),
    ADD COLUMN agent_name text CHECK (char_length(agent_name) BETWEEN 1 AND 200),
    ADD CONSTRAINT activities_agent_name_only_for_apps
        CHECK (agent_name IS NULL OR agent = 'app');

CREATE FUNCTION mark_agent_activity() RETURNS trigger
LANGUAGE plpgsql AS $$
BEGIN
    NEW.agent := nullif(current_setting('schplitt.agent', true), '');
    IF NEW.agent = 'app' THEN
        NEW.agent_name := nullif(current_setting('schplitt.agent_name', true), '');
    END IF;
    RETURN NEW;
END
$$;

CREATE TRIGGER activities_mark_agent
    BEFORE INSERT ON activities
    FOR EACH ROW EXECUTE FUNCTION mark_agent_activity();
