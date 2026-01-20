# Testing

Molecule-style without Molecule: one playbook per role in `tests/`, each with

1. `prepare.yml` (imported): refreshes apt and installs a `policy-rc.d` that stops
   maintainer scripts from starting daemons;
2. a converge play that applies the role with test variables (tagged `converge`);
3. a verify play with asserts against the result.

After that `tests/idempotence.sh <role>` runs the converge play a second time
(`--tags converge`) and fails unless the recap says `changed=0`, listing the tasks that
changed. A role that changes something on every run makes `--check --diff` useless, so
this is part of the test like everything else.

If the converge play isn't tagged, the second run does nothing and `changed=0` means
nothing, so the script also fails when nothing but fact gathering ran.

The target is the container the tests run in (`tests/inventory`, connection local), as
root. **Don't run them on a real machine.**

## The tests

| File | What it checks |
|---|---|
| `tests/base.yml` | merged apt config (only our unattended-upgrades origins), timezone, chrony, sysctl drop-in |
| `tests/users.yml` | accounts, shells, groups, authorized keys, `visudo -c` |
| `tests/sshd.yml` | effective config from `sshd -T` |
| `tests/firewall.yml` | rendered ruleset, ssh port taken from `sshd_port`, `nft -c` |
| `tests/apt_repo.yml` | docker's repo with a pasted fingerprint; wrong fingerprint and extra key are refused |
| `tests/docker.yml` | docker cli/compose/buildx, docker group, `dockerd --validate` |
| `tests/caddy.yml` | `caddy validate` / `caddy adapt` on two sites |
| `tests/monitoring.yml` | node_exporter scraped by hand, `systemd-analyze`, promtool/amtool, alert rule unit tests |
| `tests/backups.yml` | real backups into a local repository, forget policy, check, restore + diff, metrics, failure path, unmounted disk |
| `tests/vault.yml` | example inventory encrypted with a throwaway password (not a role test, no root needed, no idempotence run) |

## Running

You need a Debian 12 container with the toolchain installed. Mine is
`python:3.12-slim-bookworm` plus:

```sh
apt-get install -y --no-install-recommends ca-certificates git python3-apt
pip install --require-hashes --no-deps --only-binary=:all: -r requirements.txt
ansible-galaxy collection install -r requirements.yml
```

then, with the repo mounted (read-only is fine):

```sh
yamllint .
ansible-lint
ansible-playbook --syntax-check site.yml
ansible-playbook -i tests/inventory -c local tests/<role>.yml
tests/idempotence.sh <role>        # same container, after the line above
```

CI (`.github/workflows/ci.yml`) does exactly this, one job per role; the vault test runs
in the lint job.

## What doesn't get tested

There is no systemd and no `CAP_NET_ADMIN`/`CAP_SYS_ADMIN` in the container, so:

- services are installed and configured but not started (`*_manage_service` is false
  when systemd isn't PID 1);
- the nftables ruleset is never loaded, only checked (see the firewall docs for the
  `nft -c` trick);
- sysctl values are written but not applied;
- the monitoring stack is rendered and validated but not started, there's no docker
  daemon, so the restart handlers are only notified, never run;
- backup timers aren't started. The test runs the script and the check command by hand
  instead, against a local repository (no sftp server in there).

Roles do download what a real server would: Debian packages (restic included),
download.docker.com, the Caddy repo and the prometheus release tarballs (sha256 pinned).
