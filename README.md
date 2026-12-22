# offthegully

This repository serves as the webpages of offthegully.com and the nginx config.

## Layout

`./site` is the web root. Each directory in it is a section of the site:

| Path                       | Directory     |
| -------------------------- | ------------- |
| offthegully.com/           | `./site/index.html` |
| offthegully.com/store/     | `./site/store/` |
| offthegully.com/blog/      | `./site/blog/` |
| offthegully.com/photos/    | `./site/photos/` |
| offthegully.com/projects/  | `./site/projects/` |
| offthegully.com/chat/      | `./site/chat/` |

A directory is either:

- **Static** — put an `index.html` (and any assets) in it. Nothing else to do.
- **An app** (Next.js, etc.) — add a `route.conf` in the directory that proxies
  its path to the app's port. Copy `nginx/app-route.conf.example` and change the
  path and port. The app must be configured to live under that prefix (for
  Next.js, `basePath: '/store'`).

Adding a new directory under `site/` works the same way; no change to the main
nginx config is needed.

## Theme

`site/assets/theme.css` is the shared look: logo colors (navy `#2b324b`, sky
`#bed7ea`, sea `#5b85aa`, clay `#ea8b54`, exposed as `--otg-*` CSS variables)
and bold uppercase Aquavit for headings and nav. Pages (and apps) link it with
`<link rel="stylesheet" href="/assets/theme.css">` and reuse the header/footer
markup from any existing page. The font is self-hosted: put `aquavit.woff2`
(or `aquavit.otf`) in `site/assets/fonts/`; until then it falls back to Impact.

## Deploy

Point DNS for `offthegully.com` and `www.offthegully.com` at the server, then
from this repo:

```sh
deploy/deploy.sh bootstrap root@<server> you@example.com   # once, on a fresh Ubuntu 24.04+ box
deploy/deploy.sh deploy@<server>                           # after each push
```

Bootstrap installs nginx, certbot, git and Node, enables the firewall
(ssh/80/443) and automatic security updates, clones the repo to
`/var/www/offthegully`, gets the TLS cert and enables `nginx/offthegully.conf`.
Certs renew automatically via certbot's systemd timer.

It also creates a `deploy` user (passwordless sudo, your SSH keys) and turns
off root and password SSH logins, so connect as `deploy@<server>` afterwards,
including to re-run bootstrap.

Deploys pull `origin` on the server, so push first. Apps must be started
separately (systemd, pm2, docker, ...).
