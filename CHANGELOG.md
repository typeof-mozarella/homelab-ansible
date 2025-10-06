# Changelog

Notable changes. Format loosely follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
versions follow semver-ish (it's a homelab).

## [0.1.0] - 2025-10-06

### Added

- `base` role: packages, timezone, chrony, unattended-upgrades, sysctl drop-in.
- `users` role: accounts, authorized keys (exclusive), sudoers drop-in validated with `visudo`.
- `sshd` role: hardening drop-in in `sshd_config.d`, validated with `sshd -t`.
- `firewall` role: nftables ruleset with default drop, LAN-only ports via sets.
- `docker` role: Docker CE from the official repo, key fingerprint checked before the repo is added.
- Converge + verify playbooks for every role, run in a throwaway container.
- yamllint and ansible-lint (production profile) configs.

[0.1.0]: https://github.com/typeof-mozarella/homelab-ansible/releases/tag/v0.1.0
