# Changelog

Notable changes. Format loosely follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
versions follow semver-ish (it's a homelab).

## [0.3.0] - 2026-01-30

### Added

- `backups` role: restic from Debian, nightly backup + `forget --prune` (only the timer's
  snapshots), weekly `restic check`, pre-backup commands, `CACHEDIR.TAG` excludes,
  `backups_require_mountpoint` for repositories on a removable disk, metrics for the
  textfile collector (last success, exit code, duration, bytes added, new/changed files).
- `BackupTooOld` alert.
- `apt_repo` role: the vendor repo + pinned key logic that docker and caddy had twice.
  The fingerprint can be pasted with spaces and in lowercase.
- Example `vault.yml` (plain text, placeholders) and a test that encrypts a copy with a
  throwaway password. `docs/secrets.md`.
- Idempotence check: every role's converge runs twice, the second run must not change anything.
  Locally and in CI. It also fails when the second run didn't run anything.
- The monitoring and backups roles refuse the example placeholder passwords.

### Changed

- The bad key test cases (wrong fingerprint, extra key) moved to `tests/apt_repo.yml`.

### Fixed

- apt key check (docker, caddy) accepted a keyring that had the pinned key *and* other keys.
  It now has to be exactly one primary key, the pinned one.
- `firewall_ssh_port` follows `sshd_port`; changing only `sshd_port` locked you out.
- unattended-upgrades: our `Origins-Pattern` was appended to the stock list instead of
  replacing it.
- Prometheus, Alertmanager and Grafana weren't restarted when their bind-mounted config changed.
- The example inventory used `vault_grafana_admin_password` without defining it.

## [0.2.0] - 2025-11-30

### Added

- `caddy` role: official Cloudsmith repo with pinned key fingerprint, Caddyfile from
  `caddy_sites`, validated with `caddy validate`.
- `monitoring` role: node_exporter from the GitHub release (amd64 + arm64, sha256 pinned)
  with a systemd unit and textfile collector directory; Prometheus, Alertmanager and
  Grafana via docker compose, alert rules for down hosts, disk, memory, failed units.
- Monitoring tests check the rendered configs with promtool/amtool and unit-test the
  alert rules.
- `firewall_docker_bridge_tcp_ports` so containers can reach host ports (node_exporter).
- `docker_hosts` group in the example inventory.
- GitHub Actions: lint job and a converge job per role.
- Docs for every role and for the test setup.

### Fixed

- node_exporter tarball was re-downloaded after every reboot (it lived in `/tmp`).

## [0.1.0] - 2025-10-06

### Added

- `base` role: packages, timezone, chrony, unattended-upgrades, sysctl drop-in.
- `users` role: accounts, authorized keys (exclusive), sudoers drop-in validated with `visudo`.
- `sshd` role: hardening drop-in in `sshd_config.d`, validated with `sshd -t`.
- `firewall` role: nftables ruleset with default drop, LAN-only ports via sets.
- `docker` role: Docker CE from the official repo, key fingerprint checked before the repo is added.
- Converge + verify playbooks for every role, run in a throwaway container.
- yamllint and ansible-lint (production profile) configs.

[0.3.0]: https://github.com/typeof-mozarella/homelab-ansible/compare/v0.2.0...v0.3.0
[0.2.0]: https://github.com/typeof-mozarella/homelab-ansible/compare/v0.1.0...v0.2.0
[0.1.0]: https://github.com/typeof-mozarella/homelab-ansible/releases/tag/v0.1.0
