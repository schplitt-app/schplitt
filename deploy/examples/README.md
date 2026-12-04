# Identity providers for Schplitt

Schplitt brings no identity provider (ADR 0002). These are ready setups,
each a Compose project of its own that Schplitt reaches through the
reverse proxy like any provider. `docs/self-hosting.md` explains them.

| Directory | Provider | Memory | Notes |
|---|---|---|---|
| `rauthy/` | [Rauthy](https://github.com/sebadob/rauthy) | about 100 MB | Embedded database, passwords and passkeys; needs Docker Compose |
| `keycloak/` | [Keycloak](https://www.keycloak.org) | 1 GB or more | Own PostgreSQL, Schplitt's theme, deletes accounts with Schplitt's |

Any other OIDC provider works too if it meets the requirements in
`docs/self-hosting.md`; `schplitt check-idp` tells what is missing.
