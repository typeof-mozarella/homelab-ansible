# caddy

Caddy from the official apt repo (Cloudsmith) as the reverse proxy in front of everything.

The repo key is pinned the same way as in the docker role, both go through
[`apt_repo`](apt_repo.md) (exactly one primary key in the downloaded file, the pinned one;
the Cloudsmith key has a few subkeys, that's fine):

```
6576 0C51 EDEA 2017 CEA2  CA15 155B 6D79 CA56 EA34   Caddy Web Server <contact@caddyserver.com>
```

## Variables

| Variable | Default | Notes |
|---|---|---|
| `caddy_email` | `""` | ACME account email |
| `caddy_sites` | `[]` | see below |
| `caddy_extra_config` | `""` | appended to the Caddyfile verbatim |
| `caddy_apt_repo_url` / `caddy_apt_key_url` | Cloudsmith `caddy/stable` | |
| `caddy_apt_key_path` | `/etc/apt/keyrings/caddy-stable.asc` | |
| `caddy_apt_key_fingerprint` | `65760C51EDEA2017CEA2CA15155B6D79CA56EA34` | |
| `caddy_manage_service` | systemd present | |

```yaml
caddy_sites:
  - address: grafana.home.example
    upstream: 127.0.0.1:3000
    tls_internal: true    # caddy's own CA, for names that only exist on the LAN
  - address: files.example.net
    upstream: 127.0.0.1:8080   # public name, normal ACME certificate
```

## Notes

- The Caddyfile is checked with `caddy validate` before it replaces the old one and caddy
  is reloaded (not restarted) after a change.
- With `tls_internal` browsers will complain until you trust caddy's root certificate
  (`/var/lib/caddy/.local/share/caddy/pki/authorities/local/root.crt`).

## Test

`tests/caddy.yml` renders two sites, runs `caddy validate`, then `caddy adapt` and checks
that both hostnames ended up in the routes. Like the docker test it also runs the role with
a wrong fingerprint and expects it to fail.
