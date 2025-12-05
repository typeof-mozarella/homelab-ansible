# sshd

Key-only OpenSSH through a drop-in, `/etc/ssh/sshd_config.d/10-homelab.conf`.
The stock `sshd_config` is not touched.

## Why a drop-in

Debian's `sshd_config` includes `sshd_config.d/*.conf` at the very top and sshd keeps the
**first** value it reads for a keyword. So:

- the drop-in beats anything in the main file, no `lineinfile` gymnastics;
- it has to sort before other drop-ins. VPS images often ship `50-cloud-init.conf` with
  `PasswordAuthentication yes`; `10-` wins over that.

## Variables

| Variable | Default | Notes |
|---|---|---|
| `sshd_port` | `22` | the firewall role opens the same port |
| `sshd_listen_addresses` | `[]` | empty = all addresses |
| `sshd_permit_root_login` | `"no"` | quoted on purpose, `no` would be a boolean |
| `sshd_max_auth_tries` | `3` | |
| `sshd_allow_tcp_forwarding` | `false` | turn on for hosts you tunnel through |
| `sshd_allow_groups` | `[]` | e.g. `[sshusers]` from the users role |
| `sshd_kex_algorithms` / `sshd_ciphers` / `sshd_macs` | modern subsets | OpenSSH 9.2 (bookworm) supports all of them |

Password and keyboard-interactive authentication are always off.

## Notes

- The drop-in is validated with `sshd -t -f` before it is installed, and sshd is restarted
  by a handler only after that.
- **Lockout:** with `sshd_allow_groups` set, a user that is not in the group can't log in,
  including the one ansible connects as. Run the `users` role first.

## Test

`tests/sshd.yml` reads the effective configuration with `sshd -T` and checks that the drop-in
values won (port, root login, password auth, allowed groups).
