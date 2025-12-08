# base

The stuff every box gets: a handful of packages, timezone and chrony,
unattended-upgrades and a sysctl drop-in.

## Variables

| Variable | Default | Notes |
|---|---|---|
| `base_packages` | curl, jq, htop, tmux, ... | see `roles/base/defaults/main.yml` |
| `base_extra_packages` | `[]` | per host/group additions (`smartmontools` on the nas) |
| `base_timezone` | `Etc/UTC` | any name from `/usr/share/zoneinfo` |
| `base_chrony_pools` | `[2.debian.pool.ntp.org]` | `pool ... iburst` lines in `chrony.conf` |
| `base_unattended_origins` | Debian + Debian-Security | `Origins-Pattern` entries, `${distro_codename}` is expanded by unattended-upgrades |
| `base_unattended_reboot` | `false` | reboot automatically when an upgrade needs it |
| `base_unattended_reboot_time` | `"04:30"` | |
| `base_unattended_mail` | `""` | report address, needs a working MTA |
| `base_sysctl` | redirects off, syncookies, `kptr_restrict`, swappiness 10 | written to `/etc/sysctl.d/90-homelab.conf` |
| `base_manage_services` | systemd present | start/restart services |
| `base_sysctl_apply` | not a container | apply sysctl values right away |

## Notes

- Unattended-upgrades settings go into `52unattended-upgrades-local`, which apt reads after
  the stock `50unattended-upgrades`, so the package file is never edited and upgrades of
  the package don't prompt about it. Scalars just get overridden, but apt appends to lists,
  so the file starts with `#clear Unattended-Upgrade::Origins-Pattern;` and
  `base_unattended_origins` really replaces the stock origins instead of adding to them.
- `makestep 1 3` in chrony lets it step the clock on the first updates after boot. The pi
  has no RTC and boots in 1970 otherwise.
- In LXC/docker containers `/proc/sys` is read-only: the drop-in is still written, it's just
  not applied (`base_sysctl_apply`).

## Test

`tests/base.yml` checks the merged apt config with `apt-config dump` (including that only
our origins are left), the timezone, that
`chronyd -p` parses the config and that the sysctl drop-in has the values.
