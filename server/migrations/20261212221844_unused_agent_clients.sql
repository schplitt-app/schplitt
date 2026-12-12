-- AI apps that registered themselves at the identity provider but that
-- no user connected in Schplitt (ADR 0012). Anyone may register one
-- without signing in, so a daily job notes when it first found each such
-- client unused and deletes it at the provider after a grace period; the
-- clients then do not fill the provider's limit. A client that a user
-- connects, or that is gone, loses its row on the job's next run.
CREATE TABLE unused_agent_clients (
    client_id  text        PRIMARY KEY CHECK (length(client_id) BETWEEN 1 AND 2048),
    created_at timestamptz NOT NULL DEFAULT now(),
    updated_at timestamptz NOT NULL DEFAULT now()
);
