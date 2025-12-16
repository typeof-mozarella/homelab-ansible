# Secrets

Secrets live in one ansible-vault file per inventory,
`inventories/<name>/group_vars/homelab/vault.yml`. Everything in it is named `vault_*`
and the normal vars files reference it:

```yaml
# host_vars/nas01.yml
monitoring_grafana_admin_password: "{{ vault_grafana_admin_password }}"
```

That way `grep -r vault_grafana` shows where a secret is used without decrypting anything.

## The example

`inventories/example/group_vars/homelab/vault.yml` is **plain text** with placeholder
values, so the example inventory can be used (and tested) without a password. In your own
copy, put the real values in and encrypt it before the first commit:

```sh
cp -r inventories/example inventories/home
$EDITOR inventories/home/group_vars/homelab/vault.yml
ansible-vault encrypt inventories/home/group_vars/homelab/vault.yml
```

After that it's `ansible-vault edit ...` to change something and `ansible-vault view ...`
to look.

## The vault password

Not in the repo. Either type it every time:

```sh
ansible-playbook -i inventories/home site.yml --ask-vault-pass
```

or keep it in a file outside the checkout and point ansible at it:

```sh
install -d -m 700 ~/.config/homelab
install -m 600 /dev/null ~/.config/homelab/vault-pass   # then put the password in
export ANSIBLE_VAULT_PASSWORD_FILE=~/.config/homelab/vault-pass
```

`.gitignore` has `.vault-pass*` and `vault-pass*` in case one ends up in the checkout
anyway. Keep a copy of the password somewhere that is not the laptop (password manager),
the vault is useless without it.

## Test

`tests/vault.yml` copies the example inventory to `/tmp`, generates a random password,
encrypts the copy's `vault.yml` with it and checks that:

- the file really starts with `$ANSIBLE_VAULT;1.1;AES256` and the placeholder is gone;
- `monitoring_grafana_admin_password` for nas01 resolves through the vault with the password;
- without the password ansible refuses (`no vault secrets found`).

The password only ever exists in `/tmp` of the test container. It doesn't need root:

```sh
ansible-playbook -i tests/inventory -c local tests/vault.yml
```
