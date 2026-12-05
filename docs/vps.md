# Running Schplitt on a VPS

A walk-through for a rented server with Debian 13, Docker, Caddy, the
Keycloak example and nightly backups with restic; the Rauthy example
works the same way, noted where it differs. It sets up the host;
Schplitt itself is set up as in [self-hosting.md](self-hosting.md),
which this guide points to. The names `schplitt.example.org` and
`auth.example.org` stand for yours. With Keycloak, take 4 GB of memory
(Rauthy: 2 GB) and 20 GB of disk.

## 1. The host

Order the server with Debian 13 and your SSH public key, then log in as
root. Create your user, let it use sudo and Docker, and copy the key:

```sh
apt update && apt full-upgrade -y
apt install -y sudo git curl nftables unattended-upgrades \
  docker.io docker-compose caddy restic
adduser me
usermod -aG sudo,docker me
install -d -m 700 -o me -g me /home/me/.ssh
install -m 600 -o me -g me ~/.ssh/authorized_keys /home/me/.ssh/
```

Debian's packages get its security updates; `unattended-upgrades`
installs them every day. Log in as `me` in a second terminal before you
lock root and passwords out:

```sh
cat > /etc/ssh/sshd_config.d/10-schplitt.conf <<'EOF'
PermitRootLogin no
PasswordAuthentication no
KbdInteractiveAuthentication no
EOF
systemctl reload ssh
```

**Firewall.** Only SSH and the web are open. Every port of
`deploy/compose.yaml` and the examples binds to 127.0.0.1, so
Docker publishes nothing outside. The containers reach Caddy through the
host's public address (the server checks tokens at `OIDC_ISSUER`), so
traffic from Docker's bridges is let in:

```sh
cat > /etc/nftables.conf <<'EOF'
#!/usr/sbin/nft -f
# Replaces only this table, never Docker's.
table inet host
delete table inet host
table inet host {
  chain input {
    type filter hook input priority filter; policy drop;
    ct state established,related accept
    iif lo accept
    iifname { "docker0", "br-*" } accept
    meta l4proto { icmp, ipv6-icmp } accept
    tcp dport { 22, 80, 443 } accept
    udp dport 443 accept
  }
}
EOF
systemctl enable nftables
nft -f /etc/nftables.conf
```

The file replaces only its own table. After changing it, load it again
with `nft -f /etc/nftables.conf`; don't restart or stop the nftables
service, which empties all tables, Docker's included. Check from your computer that SSH still works
before you close the root session.

**cosign** checks the signed images. Debian's package is too old for the
signatures; install the version the releases are signed with:

```sh
curl -fsSL -o /tmp/cosign https://github.com/sigstore/cosign/releases/download/v3.1.6/cosign-linux-amd64
echo "318a99ade4156a0c4113aa983b46c0a0830fa7896a096c63121ee47b610a94c6  /tmp/cosign" | sha256sum --check
install /tmp/cosign /usr/local/bin/cosign
```

On an arm64 server, take `cosign-linux-arm64` and its SHA-256 from the
release's `cosign_checksums.txt`.

## 2. DNS

Point `schplitt.example.org`, `auth.example.org` and, if you like,
`www.schplitt.example.org` to the server: an A record for its IPv4 and an
AAAA record for its IPv6 address. Caddy fetches certificates for them
once they resolve.

## 3. Schplitt and Keycloak

As `me`:

```sh
sudo install -d -o me -g me /opt/schplitt /var/backups/schplitt
git clone https://github.com/schplitt-app/schplitt.git /opt/schplitt
cd /opt/schplitt && git checkout server-v<version>
```

Then follow [self-hosting.md](self-hosting.md): settings (1), Keycloak
(2) and e-mail (3). Keycloak starts without mail, but then nobody can
confirm their address or reset a password, so set it up before people
register; Rauthy doesn't start without it. In `deploy/.env`, name the
published images of the release you checked out:

```sh
SCHPLITT_IMAGE=ghcr.io/schplitt-app/schplitt:<version>
```

and start without `--build`, which would build the images on the server
instead (step 4 otherwise):

```sh
cd /opt/schplitt/deploy
docker compose run --rm --no-deps schplitt check-idp
docker compose pull
docker compose up -d
```

## 4. Caddy

Debian's Caddy reads `/etc/caddy/Caddyfile`. Start from
`deploy/Caddyfile.example` with your names, and add a redirect if you
pointed `www` to the server:

```
www.schplitt.example.org {
	redir https://schplitt.example.org{uri} permanent
}
```

```sh
sudo cp deploy/Caddyfile.example /etc/caddy/Caddyfile
sudo nano /etc/caddy/Caddyfile        # your names
sudo systemctl reload caddy
```

### Privacy policy and legal notice

Caddy can serve them as static pages next to Schplitt, for example from
`/srv/schplitt-legal` (`datenschutz.html`, `impressum.html`), at
`/datenschutz` and `/impressum`:

```
schplitt.example.org {
	@legal path /datenschutz /impressum /legal.css
	handle @legal {
		root * /srv/schplitt-legal
		try_files {path}.html {path}
		file_server
	}
	handle {
		reverse_proxy 127.0.0.1:8080
	}
}
```

Then name them in `deploy/.env` (`PRIVACY_POLICY_URL=https://schplitt.example.org/datenschutz`,
`LEGAL_NOTICE_URL=…`; [self-hosting.md](self-hosting.md)) and run
`docker compose up -d`.

### The admin pages

The example lets the provider's admin pages answer only private
networks, and a VPS has none. Reach them through SSH instead: as a SOCKS
proxy, the browser's requests leave from the server itself, from its own
public address. Keep the Keycloak block of the example and add the
server's addresses to it:

```
	@admin {
		path /admin* /realms/master*
		not remote_ip private_ranges 203.0.113.10/32 2001:db8::10/128
	}
```

When you need the admin pages, open the tunnel and set the browser's
proxy to SOCKS v5 at `localhost:1080` with "Proxy DNS when using SOCKS
v5" (Firefox: Settings → Network Settings), then open
`https://auth.example.org/admin` (Rauthy: `/auth/v1/admin`):

```sh
ssh -D 1080 -N me@schplitt.example.org
```

Switch the proxy off again afterwards. A VPN such as WireGuard can take
the tunnel's place later: then allow its network instead.

## 5. Backups

`deploy/backup.sh` writes a restic snapshot of the database, the
receipts, Keycloak's database (or Rauthy's data) and the `.env` files
every night, keeping 7 daily, 4 weekly and 6 monthly snapshots. As
root:

```sh
install -d -m 700 /etc/schplitt
openssl rand -base64 32 > /etc/schplitt/restic-password
chmod 600 /etc/schplitt/restic-password
cat > /etc/schplitt/backup.env <<'EOF'
RESTIC_REPOSITORY=/var/backups/schplitt/restic
RESTIC_PASSWORD_FILE=/etc/schplitt/restic-password
EOF
RESTIC_REPOSITORY=/var/backups/schplitt/restic RESTIC_PASSWORD_FILE=/etc/schplitt/restic-password restic init
cp /opt/schplitt/deploy/systemd/schplitt-backup.* /etc/systemd/system/
systemctl daemon-reload && systemctl enable --now schplitt-backup.timer
systemctl start schplitt-backup.service && journalctl -u schplitt-backup -n 5
```

Keep the restic password in your password manager as well: without it
the snapshots can't be read.

**A repository on the server itself only protects against mistakes:**
it goes down with the server, its disk or a compromised host. Copy it
off the server regularly, or name a second place in
`RESTIC_REPOSITORY`, such as an SFTP account (`sftp:user@host:/path`).

To restore, list the snapshots and restore one into a directory, then
put the files back as in [self-hosting.md](self-hosting.md), "Backups":

```sh
restic snapshots
restic restore latest --target /var/tmp/restore
```

## 6. Updates

The host updates itself (`unattended-upgrades`); reboot when
`/var/run/reboot-required` exists. Schplitt is updated by hand, one
release at a time, after reading `server/CHANGELOG.md`:

```sh
/opt/schplitt/deploy/update.sh <version>
```

It checks the images' signatures with the key in the checkout, dumps
the database to `/var/backups/schplitt`, checks out the release, pins
the images by digest in `.env`, starts them and waits until the server
is healthy. It updates the Keycloak example as well, to the version
the release's `compose.yaml` names. Keycloak reads its theme only at
start, and the update restarts it when its image changed; after a
release that only changed the theme, run `docker compose restart
keycloak` in `deploy/examples/keycloak`.
