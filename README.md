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

## Deploy

```sh
git clone <repo> /var/www/offthegully
sudo ln -s /var/www/offthegully/nginx/offthegully.conf /etc/nginx/sites-enabled/
sudo certbot certonly --webroot -w /var/www/certbot -d offthegully.com -d www.offthegully.com
sudo nginx -t && sudo systemctl reload nginx
```

After adding or removing a `route.conf`, reload nginx. Apps must be started
separately (systemd, pm2, docker, ...).
