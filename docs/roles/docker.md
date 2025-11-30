# docker

Docker CE, buildx and the compose plugin from download.docker.com.

## The apt key

The role downloads `https://download.docker.com/linux/debian/gpg` into
`/etc/apt/keyrings/docker.asc` and then reads it with `gpg --show-keys`. The repo is only
added when the pinned fingerprint is in that file:

```
9DC8 5822 9FC7 DD38 854A  E2D8 8D81 803C 0EBF CD88   Docker Release (CE deb) <docker@docker.com>
```

HTTPS only tells you that you talked to download.docker.com, the fingerprint is what
says the key is the one you expect. If Docker ever rotates the key the play stops with
both fingerprints in the message, update `docker_apt_key_fingerprint` after checking it
against Docker's install docs.

The source is a deb822 file (`/etc/apt/sources.list.d/docker.sources`) with `Signed-By`
pointing at that key only, it is not trusted for other repos.

## Variables

| Variable | Default | Notes |
|---|---|---|
| `docker_apt_repo_url` | `https://download.docker.com/linux/<distro>` | |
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
refuses. There is no daemon in the test container, nothing is started.
