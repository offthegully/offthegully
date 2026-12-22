#!/usr/bin/env bash
# Set up a fresh Ubuntu (24.04+) server to serve offthegully.com.
# Safe to re-run. Normally invoked via `deploy/deploy.sh bootstrap <host>`.
#
# Usage (as root): bootstrap.sh <repo-url> <letsencrypt-email>
#
# DNS for offthegully.com and www.offthegully.com must already point at this
# server, or the certificate request will fail.
set -euo pipefail

REPO_URL=${1:?usage: bootstrap.sh <repo-url> <letsencrypt-email>}
EMAIL=${2:?usage: bootstrap.sh <repo-url> <letsencrypt-email>}

DOMAIN=offthegully.com
APP_DIR=/var/www/offthegully
NODE_MAJOR=24

if [[ $EUID -ne 0 ]]; then
    echo "must run as root" >&2
    exit 1
fi

log() { printf '\n==> %s\n' "$*"; }

log "Installing packages"
export DEBIAN_FRONTEND=noninteractive
apt-get update -q
apt-get install -yq nginx certbot git ufw curl ca-certificates

if ! command -v node >/dev/null || [[ $(node -v) != v${NODE_MAJOR}.* ]]; then
    log "Installing Node ${NODE_MAJOR}"
    curl -fsSL "https://deb.nodesource.com/setup_${NODE_MAJOR}.x" | bash -
    apt-get install -yq nodejs
fi

log "Configuring firewall"
ufw allow OpenSSH
ufw allow 'Nginx Full'
ufw --force enable

log "Fetching site into ${APP_DIR}"
if [[ -d ${APP_DIR}/.git ]]; then
    git -C "$APP_DIR" pull --ff-only
else
    git clone "$REPO_URL" "$APP_DIR"
fi

rm -f /etc/nginx/sites-enabled/default
mkdir -p /var/www/certbot

if [[ ! -f /etc/letsencrypt/live/${DOMAIN}/fullchain.pem ]]; then
    # The real config needs the cert to exist, so first serve only the
    # ACME challenge over plain HTTP.
    log "Requesting certificate for ${DOMAIN}"
    rm -f /etc/nginx/sites-enabled/offthegully.conf
    cat > /etc/nginx/sites-enabled/offthegully-acme.conf <<EOF
server {
    listen 80;
    listen [::]:80;
    server_name ${DOMAIN} www.${DOMAIN};
    location /.well-known/acme-challenge/ { root /var/www/certbot; }
}
EOF
    nginx -t
    systemctl reload nginx

    certbot certonly --webroot -w /var/www/certbot \
        -d "$DOMAIN" -d "www.${DOMAIN}" \
        --email "$EMAIL" --agree-tos --non-interactive \
        --deploy-hook 'systemctl reload nginx'

    rm -f /etc/nginx/sites-enabled/offthegully-acme.conf
fi

log "Enabling site"
ln -sfn "${APP_DIR}/nginx/offthegully.conf" /etc/nginx/sites-enabled/offthegully.conf
nginx -t
systemctl enable nginx
systemctl reload nginx

log "Done: https://${DOMAIN}"
