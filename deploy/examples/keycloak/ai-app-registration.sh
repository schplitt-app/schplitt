#!/bin/bash
# Lets any AI app register itself at the schplitt realm, or only the
# vendors in config/realm-schplitt.yaml (ADR 0012). Run by the
# keycloak-ai-apps service after keycloak-config, with Keycloak's kcadm.sh.
#
# AI_APP_REGISTRATION=open (default) deletes Keycloak's "Trusted Hosts"
# policy for anonymous client registrations: it lets only listed hosts
# register, and cannot be turned off otherwise. Any app may then register;
# it reaches nothing until the user approves it in Schplitt.
# AI_APP_REGISTRATION=vendors brings the policy back, with no host trusted.
set -euo pipefail

kcadm() {
	/opt/keycloak/bin/kcadm.sh "$@" --config /tmp/kcadm.config
}

type=org.keycloak.services.clientregistration.policy.ClientRegistrationPolicy
mode=${AI_APP_REGISTRATION:-open}

case $mode in
open | vendors) ;;
*)
	echo "AI_APP_REGISTRATION must be open or vendors, not '$mode'" >&2
	exit 1
	;;
esac

# The admin client's secret, or (development) the admin's password.
sign_in() {
	if [ -n "${KEYCLOAK_CLIENTSECRET:-}" ]; then
		kcadm config credentials --server "$KEYCLOAK_URL" --realm master \
			--client "$KEYCLOAK_CLIENTID" --secret "$KEYCLOAK_CLIENTSECRET"
	else
		kcadm config credentials --server "$KEYCLOAK_URL" --realm master \
			--user "$KEYCLOAK_USER" --password "$KEYCLOAK_PASSWORD"
	fi
}

# Waits until keycloak-config has created the realm.
ready=false
for _ in $(seq 60); do
	if sign_in >/dev/null 2>&1 && kcadm get realms/schplitt --fields id >/dev/null 2>&1; then
		ready=true
		break
	fi
	sleep 5
done
if [ "$ready" != true ]; then
	echo "Keycloak or the schplitt realm is not there" >&2
	exit 1
fi

# The image has no awk or grep.
ids=()
while IFS=, read -r id name sub_type; do
	if [ "$name" = "Trusted Hosts" ] && [ "$sub_type" = anonymous ]; then
		ids+=("$id")
	fi
done < <(kcadm get components -r schplitt -q type="$type" --fields id,name,subType \
	--format csv --noquotes)

if [ "$mode" = open ]; then
	for id in "${ids[@]}"; do
		kcadm delete "components/$id" -r schplitt
	done
	echo "Any AI app may register; users approve each in Schplitt."
elif [ "${#ids[@]}" -eq 0 ]; then
	realm=$(kcadm get realms/schplitt --fields id --format csv --noquotes)
	kcadm create components -r schplitt -s name="Trusted Hosts" -s providerId=trusted-hosts \
		-s providerType="$type" -s subType=anonymous -s parentId="$realm" \
		-s 'config."host-sending-registration-request-must-match"=["true"]' \
		-s 'config."client-uris-must-match"=["true"]'
	echo "Only the AI vendors in the realm file may register."
else
	echo "Only the AI vendors in the realm file may register."
fi
