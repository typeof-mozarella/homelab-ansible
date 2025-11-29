# users

Admin accounts with their ssh keys and a sudoers drop-in.

## Variables

| Variable | Default | Notes |
|---|---|---|
| `users_list` | `[]` | list of users, see below |
| `users_ssh_group` | `sshusers` | every user in `users_list` is added to it; pair with `sshd_allow_groups` |
| `users_sudo_nopasswd` | `false` | `NOPASSWD` for the `sudo` group |

Each entry in `users_list`:

```yaml
users_list:
  - name: ops
    comment: Operator          # optional
    shell: /bin/bash           # default /bin/bash
    groups: [sudo]             # appended, existing groups are kept
    password: "{{ vault_ops_password_hash }}"   # optional, a crypt hash
    authorized_keys:
      - ssh-ed25519 AAAA... ops@laptop
```

## Notes

- `authorized_keys` is **exclusive**: keys that are not in the list are removed from the
  user's `authorized_keys`. That's the point (rotating a lost laptop's key), but don't
  add keys by hand on the box.
- Passwords are only set when the user is created (`update_password: on_create`).
  Make a hash with `mkpasswd -m sha-512` and keep it in the vault.
- The sudoers file is checked with `visudo -cf` before it replaces the old one, a typo
  can't lock you out of sudo.
