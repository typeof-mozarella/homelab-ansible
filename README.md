# homelab-ansible

[![ci](https://github.com/typeof-mozarella/homelab-ansible/actions/workflows/ci.yml/badge.svg)](https://github.com/typeof-mozarella/homelab-ansible/actions/workflows/ci.yml)

Ansible playbooks for my home server, a Raspberry Pi and the small VPS next to them.
Debian 12, one `site.yml`, roles that are boring on purpose.

## Roles

| Role | What it does |
|------|--------------|
| [`base`](docs/roles/base.md) | base packages, timezone + chrony, unattended-upgrades, sysctl |
| [`users`](docs/roles/users.md) | admin accounts, authorized keys, sudoers drop-in |
| [`sshd`](docs/roles/sshd.md) | key-only sshd through an `sshd_config.d` drop-in, checked with `sshd -t` |
| [`firewall`](docs/roles/firewall.md) | nftables, default drop on input, LAN-only ports, docker bridges |
| [`docker`](docs/roles/docker.md) | Docker CE from download.docker.com, apt key fingerprint pinned |
| [`caddy`](docs/roles/caddy.md) | Caddy from the official apt repo, reverse proxy sites |
| [`monitoring`](docs/roles/monitoring.md) | node_exporter (sha256-pinned release), Prometheus + Alertmanager + Grafana via compose |
| [`backups`](docs/roles/backups.md) | restic on a systemd timer, forget/prune, weekly check, metrics for node_exporter |
| [`apt_repo`](docs/roles/apt_repo.md) | helper for docker/caddy: vendor apt repo, key must be exactly the pinned one |

`site.yml` runs the base roles on every host in `homelab`, docker and caddy on
`docker_hosts`, monitoring everywhere (the stack itself only where
`monitoring_stack_enabled` is true) and backups on `backup_hosts`.

## Quick start

Toolchain (versions are pinned, the lock has hashes and is wheels only):

```sh
python3 -m venv .venv && . .venv/bin/activate
pip install --require-hashes --no-deps --only-binary=:all: -r requirements.txt
ansible-galaxy collection install -r requirements.yml
```

Make an inventory from the example and point it at your hosts:

```sh
cp -r inventories/example inventories/home
$EDITOR inventories/home/hosts.yml inventories/home/group_vars/homelab/main.yml
$EDITOR inventories/home/group_vars/homelab/vault.yml   # real secrets in here, then:
ansible-vault encrypt inventories/home/group_vars/homelab/vault.yml
```

The example `vault.yml` is plain text with placeholders. How the vault password is handled
is in [docs/secrets.md](docs/secrets.md).

Then:

```sh
ansible-playbook -i inventories/home site.yml --ask-vault-pass --check --diff
ansible-playbook -i inventories/home site.yml --ask-vault-pass
ansible-playbook -i inventories/home site.yml --ask-vault-pass --tags caddy   # just one role
```

The very first run on a fresh box usually has to go in as root
(`-u root`), after that the `users` role has created `ops` and `sshd`
turns root logins off. Do `--tags users` first and check that you can
actually log in as the new user before letting `sshd` loose.

## Layout

```
site.yml
inventories/example/     hosts.yml, group_vars/, host_vars/ (fictional hosts)
roles/<role>/            defaults, tasks, handlers, templates
tests/<role>.yml         converge + verify per role
tests/idempotence.sh     second converge, must report changed=0
tests/vault.yml          example inventory through a throwaway vault password
docs/                    one page per role, testing, secrets
```

## Tests

Every role has a converge + verify playbook in `tests/`. They run as root
inside a throwaway Debian 12 container that is the target itself
(connection local):

```sh
ansible-playbook -i tests/inventory -c local tests/monitoring.yml
tests/idempotence.sh monitoring
```

Don't run these on a machine you care about, they install packages and
rewrite `/etc`. What is and isn't covered is in [docs/testing.md](docs/testing.md).
CI runs yamllint, ansible-lint (production profile), a syntax check, the
vault test, every role's converge test and then the same converge again,
which must not change anything (`tests/idempotence.sh`).

## Not done (yet)

- no Grafana dashboards are provisioned, only the datasource;
- wireguard between the vps and home is set up by hand;
- the restic repositories have no offsite copy, the nas's usb disk is the only one;
- Debian 12 only, nothing has been tried on trixie.

## License

[MIT](LICENSE)
