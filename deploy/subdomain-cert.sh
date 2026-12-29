#!/usr/bin/env bash
# Get the *.offthegully.com wildcard cert and enable nginx/subdomains.conf.
# Safe to re-run. Normally invoked via `deploy/deploy.sh cert <host>`, after
# bootstrap.
#
# A wildcard cert needs a DNS challenge, so certbot needs a DigitalOcean API
# token with read and write access to Domains (DigitalOcean → API →
# Tokens), to add and remove a TXT record. It's asked for
# once and kept in /etc/letsencrypt/digitalocean.ini (root only).
set -euo pipefail

DOMAIN=offthegully.com
CERT_NAME=subdomains.${DOMAIN}
CREDENTIALS=/etc/letsencrypt/digitalocean.ini
APP_DIR=/var/www/offthegully
SITES_DIR=/var/www/subdomains

if [[ $EUID -ne 0 ]]; then
    echo "must run as root" >&2
    exit 1
fi

log() { printf '\n==> %s\n' "$*"; }

log "Installing certbot's DigitalOcean DNS plugin"
export DEBIAN_FRONTEND=noninteractive
apt-get install -yq python3-certbot-dns-digitalocean

if [[ ! -s $CREDENTIALS ]]; then
    read -rsp "DigitalOcean API token: " token
    echo
    [[ -n $token ]] || { echo "no token given" >&2; exit 1; }
    install -d -m 700 /etc/letsencrypt
    (umask 077 && printf 'dns_digitalocean_token = %s\n' "$token" > "$CREDENTIALS")
fi

if [[ ! -f /etc/letsencrypt/live/${CERT_NAME}/fullchain.pem ]]; then
    log "Requesting certificate for *.${DOMAIN}"
    certbot certonly --dns-digitalocean \
        --dns-digitalocean-credentials "$CREDENTIALS" \
        --dns-digitalocean-propagation-seconds 60 \
        --cert-name "$CERT_NAME" -d "*.${DOMAIN}" \
        --agree-tos --non-interactive \
        --deploy-hook 'systemctl reload nginx'
fi

log "Enabling subdomains"
install -d -m 755 "$SITES_DIR"
ln -sfn "${APP_DIR}/nginx/subdomains.conf" /etc/nginx/sites-enabled/subdomains.conf
nginx -t
systemctl reload nginx

log "Done: deploy the sites with deploy/deploy.sh pages <host>"
