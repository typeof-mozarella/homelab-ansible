# backups

restic on a systemd timer: a nightly backup with `forget --prune` afterwards, a weekly
`restic check`, and a metrics file for node_exporter so a backup that silently stopped
running turns into an alert.

restic comes from the Debian archive (0.14 on bookworm). It's not the newest, but it
comes from the same signed mirror as everything else and unattended-upgrades keeps it
patched. No binaries from random places.

## What ends up on the host

```
/etc/restic/password            0600, the repository password
/etc/restic/restic.env          0600, RESTIC_REPOSITORY, backend credentials
/etc/restic/excludes            one pattern per line
/usr/local/sbin/restic-env      restic with the settings above
/usr/local/sbin/restic-backup   backup + forget/prune + metrics
/etc/systemd/system/restic-backup.{service,timer}
/etc/systemd/system/restic-check.{service,timer}
```

`restic-env` is for doing things by hand with the same settings as the timer:

```sh
sudo restic-env snapshots
sudo restic-env ls latest /etc/nftables.conf
sudo restic-env restore latest --target /tmp/restore --include /etc/nftables.conf
sudo restic-env mount /mnt/restic      # browse it, needs fuse
```

## Variables

| Variable | Default | Notes |
|---|---|---|
| `backups_repository` | `""` | **required**, anything restic takes: `/mnt/backup/restic`, `sftp:user@host:/path`, ... |
| `backups_password` | `""` | **required**, from the vault |
| `backups_require_mountpoint` | `""` | e.g. `/mnt/backup`: do nothing (no init, no backup) unless it's mounted |
| `backups_environment` | `{}` | backend credentials (`AWS_ACCESS_KEY_ID`, `B2_ACCOUNT_KEY`, ...), vault too |
| `backups_paths` | `/etc`, `/home`, `/root` | |
| `backups_excludes` | `/home/*/.cache`, `*.tmp` | restic exclude patterns |
| `backups_exclude_caches` | `true` | skip directories with a `CACHEDIR.TAG` |
| `backups_one_file_system` | `false` | don't descend into other mounts below `backups_paths` |
| `backups_pre_commands` | `[]` | shell commands run before the backup (database dumps), a failing one fails the run |
| `backups_schedule` | `*-*-* 03:15:00` | systemd `OnCalendar` |
| `backups_randomized_delay` | `30min` | so two hosts on one repository don't start at the same second |
| `backups_keep_daily` / `_weekly` / `_monthly` | `7` / `4` / `6` | `forget --prune` policy |
| `backups_check_schedule` | `Sun *-*-* 05:00:00` | |
| `backups_check_read_data_subset` | `5%` | `restic check --read-data-subset`, `""` for a structure-only check |
| `backups_init_repository` | `true` | run `restic init` when there is no repository yet |
| `backups_textfile_dir` | `/var/lib/node_exporter/textfile` | where the metrics go, skipped if it doesn't exist |
| `backups_manage_timers` | systemd present | enable/start the timers |
| `backups_packages` | `restic`, `jq` | |
| `backups_config_dir` | `/etc/restic` | password, env file, excludes |

## Forget and prune

After every backup the script runs `restic forget --prune --tag scheduled` with the keep
policy. Only snapshots with the `scheduled` tag (the ones the timer makes) are touched. A
snapshot you made by hand before an upgrade stays until you forget it yourself.

## Metrics

`restic_backup.prom` in the textfile directory:

| Metric | |
|---|---|
| `restic_backup_last_run_timestamp_seconds` | end of the last run, successful or not |
| `restic_backup_last_success_timestamp_seconds` | end of the last successful run, kept when a run fails |
| `restic_backup_last_exit_code` | `0` is good |
| `restic_backup_duration_seconds` | |
| `restic_backup_added_bytes` | from restic's json summary, what the last backup added to the repository |
| `restic_backup_files_new` / `restic_backup_files_changed` | same |

The monitoring role has a `BackupTooOld` alert on the success timestamp (36 hours). A
failed run also leaves `restic-backup.service` failed, which `SystemdUnitFailed` catches.

## sftp repositories

vps01 backs up to the nas over wireguard (`sftp:restic@10.8.0.2:...`). The role doesn't
set up the ssh side:

- root on the backed up host needs a key that the target's `restic` user accepts (an
  `authorized_keys` line with `restrict` is enough for sftp);
- the target's host key has to be in root's `known_hosts` before the first run, otherwise
  ssh asks and restic gives up. `sudo ssh restic@10.8.0.2` once and say yes.

The repository check in the role fails on anything except "no repository there", so a
missing key or host key shows up when the role runs, not at 3 in the morning.

## Restoring a whole host

Roughly what I'd do after a dead disk:

1. reinstall Debian, run `site.yml` (the backups role sees the existing repository and
   leaves it alone, `restic init` only happens when there is none);
2. `sudo restic-env snapshots --host <old hostname>` to find the snapshot;
3. restore into a scratch directory, not over `/`:
   `sudo restic-env restore <id> --target /srv/restore`;
4. copy back what's needed (`/srv`, `/home`, bits of `/etc`), the rest comes from ansible
   anyway.

## The password

Without the repository password the backup is useless. It's in the vault, and it should
also be somewhere that doesn't burn down together with the nas (password manager,
paper).

## Test

`tests/backups.yml` points the role at a local repository in the container and then does
what the timer would do, by hand:

- runs `restic-backup` twice with a manual snapshot in between and checks that forget
  kept one scheduled snapshot plus the manual one;
- runs the command from `restic-check.service`;
- restores the snapshot to `/tmp` and diffs it against the original;
- checks the metrics file (and that node_exporter can read it);
- moves the repository away, expects the run to fail and the success timestamp to stay.

Timers aren't started, there's no systemd in the container; the units go through
`systemd-analyze verify`.
