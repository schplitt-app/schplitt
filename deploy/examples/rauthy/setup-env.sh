#!/usr/bin/env bash
# Prepares Rauthy for Schplitt (ADR 0002), in two steps:
#
#   deploy/examples/rauthy/setup-env.sh
#     writes deploy/examples/rauthy/.env with fresh secrets. It takes the
#     address, the bind address, PUBLIC_URL and the SMTP settings from
#     deploy/.env where it has them (also from an earlier Keycloak setup);
#     what is missing it names at the end. It never overwrites an existing .env.
#
#   deploy/examples/rauthy/setup-env.sh --switch
#     once Rauthy runs: points deploy/.env at Rauthy (OIDC_ISSUER, the web
#     client's secret, no Keycloak account deletion, no keycloak profile).
#     It keeps a copy of the old file as deploy/.env.before-rauthy.
set -euo pipefail

here=$(cd "$(dirname "$0")" && pwd)
rauthy_env="$here/.env"
schplitt_env="$here/../../.env"

# The value of KEY in an .env file, without quotes; empty if missing.
value() {
	local file=$1 key=$2
	[ -f "$file" ] || return 0
	sed -n "s/^${key}=//p" "$file" | tail -n 1 | sed -e 's/^"\(.*\)"$/\1/' -e "s/^'\(.*\)'$/\1/"
}

# Sets KEY=VALUE in an .env file: replaces the line, or appends one.
set_value() {
	local file=$1 key=$2 new=$3
	if grep -q "^${key}=" "$file"; then
		local escaped
		escaped=$(printf '%s' "$new" | sed 's/[&|\\]/\\&/g')
		sed -i "s|^${key}=.*|${key}=${escaped}|" "$file"
	else
		printf '%s=%s\n' "$key" "$new" >>"$file"
	fi
}

if [ "${1:-}" = "--switch" ]; then
	[ -f "$rauthy_env" ] || { echo "No $rauthy_env; run without --switch first." >&2; exit 1; }
	[ -f "$schplitt_env" ] || { echo "No deploy/.env to switch." >&2; exit 1; }
	host=$(value "$rauthy_env" RAUTHY_HOST)
	secret=$(value "$rauthy_env" OIDC_WEB_CLIENT_SECRET)
	cp -p "$schplitt_env" "$schplitt_env.before-rauthy"
	set_value "$schplitt_env" OIDC_ISSUER "https://$host/auth/v1/"
	set_value "$schplitt_env" OIDC_WEB_CLIENT_SECRET "$secret"
	set_value "$schplitt_env" KEYCLOAK_ACCOUNTS_CLIENT_SECRET ""
	profiles=$(value "$schplitt_env" COMPOSE_PROFILES)
	if [ -n "$profiles" ]; then
		without=$(printf '%s' "$profiles" | tr ',' '\n' | grep -v '^keycloak$' | paste -sd, -)
		set_value "$schplitt_env" COMPOSE_PROFILES "$without"
	fi
	cat <<EOF
deploy/.env now uses Rauthy at https://$host/auth/v1/
(the old file is deploy/.env.before-rauthy). Next, in deploy/:
  docker compose run --rm --no-deps schplitt check-idp
  docker compose up -d --remove-orphans
EOF
	exit 0
fi

if [ -e "$rauthy_env" ]; then
	echo "$rauthy_env exists already; nothing changed." >&2
	exit 1
fi

# From deploy/.env, where there is one.
public_url=$(value "$schplitt_env" PUBLIC_URL)
public_url=${public_url%/}
host=$(value "$schplitt_env" KEYCLOAK_URL)
host=${host#*://}
host=${host%%/*}
# Where the reverse proxy reached Keycloak; Rauthy keeps the address (a
# proxy on another machine needs it) on a port of its own.
bind=$(value "$schplitt_env" KEYCLOAK_BIND)
smtp_host=$(value "$schplitt_env" SMTP_HOST)
smtp_port=$(value "$schplitt_env" SMTP_PORT)
smtp_user=$(value "$schplitt_env" SMTP_USER)
smtp_password=$(value "$schplitt_env" SMTP_PASSWORD)
smtp_from=$(value "$schplitt_env" SMTP_FROM)
# Keycloak's switches, as Rauthy's mode.
smtp_tls=""
if [ "$(value "$schplitt_env" SMTP_SSL)" = "true" ]; then
	smtp_tls=tls
elif [ -n "$smtp_host" ]; then
	smtp_tls=starttls
fi

key_id=$(openssl rand -hex 4)
umask 077
{
	sed -e '/^RAUTHY_HOST=/d' -e '/^RAUTHY_BIND=/d' -e '/^SCHPLITT_PUBLIC_URL=/d' -e '/^OIDC_WEB_CLIENT_SECRET=/d' \
		-e '/^RAUTHY_API_KEY=/d' -e '/^RAUTHY_ENC_KEY_ID=/d' -e '/^RAUTHY_ENC_KEY=/d' \
		-e '/^RAUTHY_HIQLITE_SECRET_RAFT=/d' -e '/^RAUTHY_HIQLITE_SECRET_API=/d' \
		-e '/^SMTP_/d' -e '/^RAUTHY_ADMIN_EMAIL=/d' "$here/.env.example"
	echo
	echo "# --- Filled in by setup-env.sh on $(date +%F) ---"
	echo "RAUTHY_HOST=${host:-auth.example.org}"
	echo "RAUTHY_BIND=$bind"
	echo "SCHPLITT_PUBLIC_URL=${public_url:-https://schplitt.example.org}"
	echo "OIDC_WEB_CLIENT_SECRET=$(openssl rand -hex 32)"
	echo "RAUTHY_API_KEY=$(openssl rand -hex 40)"
	echo "RAUTHY_ENC_KEY_ID=$key_id"
	echo "RAUTHY_ENC_KEY=$(openssl rand -base64 32)"
	echo "RAUTHY_HIQLITE_SECRET_RAFT=$(openssl rand -hex 24)"
	echo "RAUTHY_HIQLITE_SECRET_API=$(openssl rand -hex 24)"
	echo "SMTP_HOST=$smtp_host"
	echo "SMTP_PORT=$smtp_port"
	echo "SMTP_TLS_MODE=$smtp_tls"
	echo "SMTP_USER=$smtp_user"
	echo "SMTP_PASSWORD=$smtp_password"
	echo "SMTP_FROM=$smtp_from"
	echo "# Rauthy's admin; compose refuses to start until it is set. It takes"
	echo "# the address only at the first start."
	echo "RAUTHY_ADMIN_EMAIL="
} >"$rauthy_env"
chmod 600 "$rauthy_env"

echo "Wrote $rauthy_env with new secrets."
missing=()
[ -n "$host" ] || missing+=("RAUTHY_HOST (Rauthy's public host)")
[ -n "$public_url" ] || missing+=("SCHPLITT_PUBLIC_URL (PUBLIC_URL of deploy/.env)")
[ -n "$smtp_host" ] || missing+=("SMTP_HOST and the other SMTP_ lines")
[ -n "$smtp_from" ] || missing+=("SMTP_FROM")
missing+=("RAUTHY_ADMIN_EMAIL (your address; Rauthy takes it only at the first start)")
echo "Check, and fill in:"
if [ -n "$bind" ]; then
	echo "  - RAUTHY_BIND=$bind, from KEYCLOAK_BIND: point the reverse proxy at $bind:8280"
fi
for item in "${missing[@]}"; do echo "  - $item"; done
cat <<EOF
Then, in deploy/examples/rauthy/:
  docker compose up -d
  docker compose logs rauthy | grep -i password
and once Rauthy answers at https://<RAUTHY_HOST>/auth/v1/:
  ./setup-env.sh --switch
EOF
