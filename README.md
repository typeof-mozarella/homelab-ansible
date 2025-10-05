# homelab-ansible

Ansible playbooks for my home server and the small VPS next to it. Debian 12,
one `site.yml`, roles that are boring on purpose.

## Roles

| Role       | What it does                                                                |
|------------|-----------------------------------------------------------------------------|
| `base`     | base packages, timezone + chrony, unattended-upgrades, sysctl               |
| `users`    | admin accounts, authorized keys, sudoers drop-in                            |
| `sshd`     | key-only sshd through an `sshd_config.d` drop-in, checked with `sshd -t`    |
| `firewall` | nftables, default drop on input, a few ports open to the LAN only           |
| `docker`   | Docker CE from download.docker.com, apt key fingerprint pinned              |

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
```

Then:

```sh
ansible-playbook -i inventories/home site.yml --check --diff
ansible-playbook -i inventories/home site.yml
```

The very first run on a fresh box usually has to go in as root
(`-u root`), after that the `users` role has created `ops` and `sshd`
turns root logins off. Do `--tags users` first and check that you can
actually log in as the new user before letting `sshd` loose.

## Tests

Every role has a converge + verify playbook in `tests/`. They run as root
inside a throwaway Debian 12 container that is the target itself
(connection local), with the toolchain from `requirements.txt` installed:

```sh
ansible-playbook -i tests/inventory -c local tests/docker.yml
```

Don't run these on a machine you care about, they install packages and
rewrite `/etc`. Things that need systemd (starting services, reloading
nftables) are skipped when there is no systemd.

## License

MIT
