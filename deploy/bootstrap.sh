#!/usr/bin/env bash
# Set up a fresh Ubuntu (24.04+) server to serve offthegully.com.
# Safe to re-run. Normally invoked via `deploy/deploy.sh bootstrap <host>`.
#
# Usage (as root): bootstrap.sh <repo-url> <letsencrypt-email>
#
# DNS for offthegully.com and www.offthegully.com must already point at this
# server, or the certificate request will fail.
#
# Creates a `deploy` user with passwordless sudo and the SSH keys of whoever
# ran this, then disables root and password SSH logins. Connect as
# deploy@<host> afterwards.
set -euo pipefail

REPO_URL=${1:?usage: bootstrap.sh <repo-url> <letsencrypt-email>}
EMAIL=${2:?usage: bootstrap.sh <repo-url> <letsencrypt-email>}

DOMAIN=offthegully.com
APP_DIR=/var/www/offthegully
NODE_MAJOR=24
DEPLOY_USER=deploy

if [[ $EUID -ne 0 ]]; then
    echo "must run as root" >&2
    exit 1
fi

log() { printf '\n==> %s\n' "$*"; }

log "Installing packages"
export DEBIAN_FRONTEND=noninteractive
apt-get update -q
apt-get install -yq nginx certbot git ufw curl ca-certificates unattended-upgrades

if ! command -v node >/dev/null || [[ $(node -v) != v${NODE_MAJOR}.* ]]; then
    log "Installing Node ${NODE_MAJOR}"
    curl -fsSL "https://deb.nodesource.com/setup_${NODE_MAJOR}.x" | bash -
    apt-get install -yq nodejs
fi

log "Enabling automatic security updates"
cat > /etc/apt/apt.conf.d/20auto-upgrades <<EOF
APT::Periodic::Update-Package-Lists "1";
APT::Periodic::Unattended-Upgrade "1";
EOF

log "Setting up ${DEPLOY_USER} user"
if ! id "$DEPLOY_USER" >/dev/null 2>&1; then
    adduser --disabled-password --gecos '' "$DEPLOY_USER"
fi
usermod -aG sudo "$DEPLOY_USER"
echo "${DEPLOY_USER} ALL=(ALL) NOPASSWD:ALL" > "/etc/sudoers.d/90-${DEPLOY_USER}"
chmod 440 "/etc/sudoers.d/90-${DEPLOY_USER}"
visudo -cf "/etc/sudoers.d/90-${DEPLOY_USER}"

# Give deploy the keys of root and of the sudo user running this (e.g. ubuntu).
DEPLOY_HOME=$(getent passwd "$DEPLOY_USER" | cut -d: -f6)
install -d -m 700 -o "$DEPLOY_USER" -g "$DEPLOY_USER" "${DEPLOY_HOME}/.ssh"
key_sources=(/root/.ssh/authorized_keys "${DEPLOY_HOME}/.ssh/authorized_keys")
if [[ -n ${SUDO_USER:-} ]]; then
    key_sources+=("$(getent passwd "$SUDO_USER" | cut -d: -f6)/.ssh/authorized_keys")
fi
keys=$(cat "${key_sources[@]}" 2>/dev/null | grep -E '^(ssh-|ecdsa-|sk-)' | sort -u || true)
printf '%s\n' "$keys" | sed '/^$/d' \
    | install -m 600 -o "$DEPLOY_USER" -g "$DEPLOY_USER" /dev/stdin "${DEPLOY_HOME}/.ssh/authorized_keys"

log "Hardening SSH"
if [[ -s ${DEPLOY_HOME}/.ssh/authorized_keys ]]; then
    # sshd uses the first value it sees and Ubuntu includes sshd_config.d/*
    # before the main config, so 00- beats e.g. 50-cloud-init.conf.
    cat > /etc/ssh/sshd_config.d/00-hardening.conf <<EOF
PermitRootLogin no
PasswordAuthentication no
KbdInteractiveAuthentication no
PubkeyAuthentication yes
EOF
    sshd -t
    systemctl reload ssh || systemctl restart ssh
else
    echo "warning: no SSH keys found for ${DEPLOY_USER}; leaving SSH config alone to avoid a lockout" >&2
fi

log "Configuring firewall"
ufw allow OpenSSH
ufw allow 'Nginx Full'
ufw --force enable

log "Fetching site into ${APP_DIR}"
if [[ -d ${APP_DIR}/.git ]]; then
    git -C "$APP_DIR" fetch -q origin
    git -C "$APP_DIR" reset -q --hard '@{u}'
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

log "Done: https://${DOMAIN} (deploy with ${DEPLOY_USER}@<host>)"
