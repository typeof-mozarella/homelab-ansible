# docker

Docker CE, buildx and the compose plugin from download.docker.com.

## The apt key

The role downloads `https://download.docker.com/linux/debian/gpg` into
`/etc/apt/keyrings/docker.asc` and then reads it with `gpg --show-keys`. The repo is only
added when that file holds exactly one primary key and it is the pinned one:

```
9DC8 5822 9FC7 DD38 854A  E2D8 8D81 803C 0EBF CD88   Docker Release (CE deb) <docker@docker.com>
```

HTTPS only tells you that you talked to download.docker.com, the fingerprint is what
says the key is the one you expect. "The pinned key plus another one" is refused as well:
apt trusts every key in a `Signed-By` file, so an extra key in there could sign the repo.
Subkeys of the pinned key are fine (they need the primary key's signature to exist).

If Docker ever rotates the key the play stops with the fingerprints in the message.
Check the new one against Docker's install docs, update `docker_apt_key_fingerprint`
and delete the old file, `get_url` doesn't download over an existing one.

The source is a deb822 file (`/etc/apt/sources.list.d/docker.sources`) with `Signed-By`
pointing at that key only, it is not trusted for other repos.

All of this (download, check, source file) is done by the [`apt_repo`](apt_repo.md) role,
which caddy uses too.

## Variables

| Variable | Default | Notes |
|---|---|---|
| `docker_apt_repo_url` | `https://download.docker.com/linux/<distro>` | |
| `docker_apt_key_url` | `<repo url>/gpg` | |
| `docker_apt_key_path` | `/etc/apt/keyrings/docker.asc` | |
| `docker_apt_key_fingerprint` | `9DC858229FC7DD38854AE2D88D81803C0EBFCD88` | |
| `docker_packages` | docker-ce, cli, containerd.io, buildx, compose | |
| `docker_daemon_options` | `log-driver: local`, `max-size: 10m`, `live-restore: true` | dumped to `/etc/docker/daemon.json`, checked with `dockerd --validate` |
| `docker_users` | `[]` | added to the `docker` group, which is as good as root |
| `docker_manage_service` | systemd present | |

## Notes

- Distro packages that conflict (`docker.io`, `containerd`, `runc`, `podman-docker`, ...)
  are removed first.
- `live-restore` keeps containers running while dockerd restarts (daemon.json changes,
  upgrades). It doesn't work with swarm, which I don't use.

## Test

`tests/docker.yml` installs everything, runs `docker --version`, `docker compose version`,
`dockerd --validate`, and runs the role once more with a wrong fingerprint to check that it
refuses. The extra-key case is in the `apt_repo` test. There is no daemon in the test container, nothing is started.
