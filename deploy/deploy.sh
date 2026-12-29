#!/usr/bin/env bash
# Deploy offthegully.com from your machine.
#
#   deploy/deploy.sh bootstrap <user@host> <letsencrypt-email>   first-time server setup
#   deploy/deploy.sh cert <user@host>                            once, after bootstrap: wildcard cert for subdomains
#   deploy/deploy.sh <user@host>                                 deploy the site and the subdomain pages
#   deploy/deploy.sh pages <user@host>                           deploy only the subdomain pages
#
# Bootstrap as whatever user the host gave you (root, ubuntu); it disables
# root login, so use deploy@<host> from then on.
#
# The server pulls from origin, so push before deploying. Subdomain pages
# come from the main branch of each repo in deploy/subdomains.txt, so push
# those too.
set -euo pipefail

cd "$(dirname "$0")/.."

APP_DIR=/var/www/offthegully
SITES_DIR=/var/www/subdomains
SITES_LIST=deploy/subdomains.txt
SITES_BRANCH=main

usage() {
    sed -n '4,7s/^# //p' "$0" >&2
    exit 1
}

# Upload <dir> from the tip of each listed repo's main branch to
# $SITES_DIR/<subdomain>/. The clone is made here, so the server needs no
# access to the repos. Each site is unpacked beside the live one and then
# swapped in, so visitors never see a half-uploaded site.
deploy_pages() {
    local host=$1 sub repo dir
    PAGES_TMP=$(mktemp -d)
    trap 'rm -rf "$PAGES_TMP"' EXIT

    # Runs as root on the server; $1 is the subdomain, the tarball is stdin.
    local swap='set -e
        live=$0/$1 new=$0/.$1.new old=$0/.$1.old
        rm -rf "$new" "$old"
        mkdir -p "$new"
        tar -x --no-same-owner --no-same-permissions -C "$new"
        chmod -R u=rwX,go=rX "$new"
        if [ -e "$live" ]; then mv "$live" "$old"; fi
        mv "$new" "$live"
        rm -rf "$old"'

    while read -r -u 3 sub repo dir _; do
        [[ -z $sub || $sub == \#* ]] && continue
        if [[ ! $sub =~ ^[a-z0-9-]+$ || -z $dir ]]; then
            echo "error: bad line in ${SITES_LIST}: $sub $repo $dir" >&2
            exit 1
        fi
        printf '\n==> %s.offthegully.com <- %s (%s:%s)\n' "$sub" "$repo" "$SITES_BRANCH" "$dir"

        # Shallow, and file contents are fetched only for what's archived.
        git clone -q --depth 1 --branch "$SITES_BRANCH" --filter=blob:none --no-checkout \
            "$repo" "${PAGES_TMP}/${sub}"
        if ! git -C "${PAGES_TMP}/${sub}" cat-file -e "HEAD:${dir}" 2>/dev/null; then
            echo "error: ${repo} has no ${dir}/ on ${SITES_BRANCH}" >&2
            exit 1
        fi
        git -C "${PAGES_TMP}/${sub}" archive --format=tar "HEAD:${dir}" \
            | ssh "$host" "sudo bash -c $(printf %q "$swap") $SITES_DIR $sub"
    done 3< "$SITES_LIST"
}

if [[ ${1:-} == cert ]]; then
    HOST=${2:-}
    [[ -n $HOST ]] || usage
    ssh "$HOST" "test -f ${APP_DIR}/nginx/subdomains.conf" \
        || { echo "error: server has no nginx/subdomains.conf yet; push and deploy first" >&2; exit 1; }
    scp deploy/subdomain-cert.sh "${HOST}:/tmp/otg-subdomain-cert.sh"
    ssh -t "$HOST" "sudo bash /tmp/otg-subdomain-cert.sh; status=\$?; rm -f /tmp/otg-subdomain-cert.sh; exit \$status"
    exit
fi

if [[ ${1:-} == pages ]]; then
    HOST=${2:-}
    [[ -n $HOST ]] || usage
    deploy_pages "$HOST"
    exit
fi

if [[ ${1:-} == bootstrap ]]; then
    HOST=${2:-}
    EMAIL=${3:-}
    [[ -n $HOST && -n $EMAIL ]] || usage
    REPO_URL=$(git remote get-url origin)

    scp deploy/bootstrap.sh "${HOST}:/tmp/otg-bootstrap.sh"
    ssh -t "$HOST" "sudo bash /tmp/otg-bootstrap.sh '$REPO_URL' '$EMAIL' && rm /tmp/otg-bootstrap.sh"
    exit
fi

HOST=${1:-}
[[ -n $HOST ]] || usage

git fetch -q origin
if ! upstream=$(git rev-parse '@{u}' 2>/dev/null) || [[ $(git rev-parse HEAD) != "$upstream" ]]; then
    echo "warning: local HEAD isn't what's pushed; the server deploys origin" >&2
fi

# The server's checkout mirrors origin: reset rather than pull, so a
# force-pushed branch still deploys. Untracked files (generated pages, app
# dirs in site/) are left alone. Pages are built from src/ on the server
# (scripts/build.sh); a failed build leaves the live site as it was.
ssh -t "$HOST" "cd $APP_DIR && sudo git fetch -q origin && sudo git reset -q --hard '@{u}' \
    && sudo npm ci --ignore-scripts --no-audit --no-fund \
    && sudo npm run build \
    && sudo nginx -t && sudo systemctl reload nginx"

if ssh "$HOST" "test -L /etc/nginx/sites-enabled/subdomains.conf"; then
    deploy_pages "$HOST"
else
    echo "note: subdomains aren't enabled yet; run deploy/deploy.sh cert $HOST" >&2
fi
