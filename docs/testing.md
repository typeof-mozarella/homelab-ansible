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

The target is the container the tests run in (`tests/inventory`, connection local), as
root. **Don't run them on a real machine.**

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

CI (`.github/workflows/ci.yml`) does exactly this, one job per role.

## What doesn't get tested

There is no systemd and no `CAP_NET_ADMIN`/`CAP_SYS_ADMIN` in the container, so:

- services are installed and configured but not started (`*_manage_service` is false
  when systemd isn't PID 1);
- the nftables ruleset is never loaded, only checked (see the firewall docs for the
  `nft -c` trick);
- sysctl values are written but not applied;
- the monitoring stack is rendered and validated but not started, there's no docker
  daemon.

Roles do download what a real server would: Debian packages, download.docker.com, the
Caddy repo and the prometheus release tarballs (sha256 pinned).
