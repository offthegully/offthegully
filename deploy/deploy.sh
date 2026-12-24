#!/usr/bin/env bash
# Deploy offthegully.com from your machine.
#
#   deploy/deploy.sh bootstrap <user@host> <letsencrypt-email>   first-time server setup
#   deploy/deploy.sh <user@host>                                 pull latest, build, reload nginx
#
# Bootstrap as whatever user the host gave you (root, ubuntu); it disables
# root login, so use deploy@<host> from then on.
#
# The server pulls from origin, so push before deploying.
set -euo pipefail

cd "$(dirname "$0")/.."

APP_DIR=/var/www/offthegully

usage() {
    sed -n '4,5s/^# //p' "$0" >&2
    exit 1
}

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
