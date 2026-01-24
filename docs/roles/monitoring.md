# monitoring

Two parts:

1. **node_exporter** on every host, as a plain binary from the GitHub release with a
   systemd unit.
2. **The stack**, Prometheus + Alertmanager + Grafana with docker compose, on one host
   (`monitoring_stack_enabled`). Needs the docker role.

## node_exporter

The tarball is downloaded from `github.com/prometheus/node_exporter/releases` and checked
against the sha256 in `monitoring_node_exporter_checksums` (taken from the release's
`sha256sums.txt`). A mismatch fails the download. amd64 and arm64 are pinned; to bump,
change the version and both checksums together.

| Variable | Default | Notes |
|---|---|---|
| `monitoring_node_exporter_version` | `1.9.1` | |
| `monitoring_node_exporter_checksums` | amd64 + arm64 | |
| `monitoring_node_exporter_url` | the GitHub release tarball | built from the version and architecture |
| `monitoring_node_exporter_listen_address` | `0.0.0.0:9100` | restrict with the firewall (`firewall_lan_tcp_ports`, `firewall_docker_bridge_tcp_ports`) |
| `monitoring_node_exporter_collectors` | `[systemd]` | extra `--collector.*` flags |
| `monitoring_node_exporter_textfile_dir` | `/var/lib/node_exporter/textfile` | `*.prom` files in here are exported |

## The stack

Rendered into `/opt/monitoring`:

```
compose.yml
prometheus/prometheus.yml
prometheus/rules/node.yml
alertmanager/alertmanager.yml
grafana/grafana.env          (0600, admin password)
grafana/provisioning/datasources/prometheus.yml
```

| Variable | Default | Notes |
|---|---|---|
| `monitoring_stack_enabled` | `true` | |
| `monitoring_stack_dir` | `/opt/monitoring` | compose project directory |
| `monitoring_prometheus_image` | `prom/prometheus:v3.5.0` | |
| `monitoring_alertmanager_image` | `prom/alertmanager:v0.28.1` | |
| `monitoring_grafana_image` | `grafana/grafana:12.1.1` | |
| `monitoring_bind_address` | `127.0.0.1` | ports are only published here |
| `monitoring_prometheus_port` / `_alertmanager_port` / `_grafana_port` | `9090` / `9093` / `3000` | host side of the published ports |
| `monitoring_prometheus_retention` | `30d` | |
| `monitoring_scrape_interval` | `30s` | also the rule evaluation interval |
| `monitoring_node_targets` | `[host.docker.internal:9100]` | the docker host itself via `host-gateway` |
| `monitoring_extra_scrape_configs` | `[]` | more `scrape_configs` entries |
| `monitoring_grafana_admin_user` | `admin` | |
| `monitoring_grafana_admin_password` | `""` | **required**, from the vault; only used on grafana's first start |
| `monitoring_grafana_root_url` | `""` | e.g. `https://grafana.home.example` behind caddy |
| `monitoring_alertmanager_receivers` | `[]` | alertmanager receiver objects, the first is the default |
| `monitoring_alertmanager_default_receiver` | first receiver, else `blackhole` | |
| `monitoring_alertmanager_repeat_interval` | `4h` | |
| `monitoring_manage_services` | systemd present | start node_exporter and the stack, run the restart handlers |

The compose file is checked with `docker compose config` before it is written and the
stack is brought up with `community.docker.docker_compose_v2`.

The config files are bind mounted, so compose doesn't notice when they change. Handlers
restart the container that reads them:

| Changed | Restarted |
|---|---|
| `prometheus.yml`, alert rules | prometheus |
| `alertmanager.yml` | alertmanager |
| grafana datasource | grafana |

`grafana.env` doesn't need one, compose sees the new environment and recreates grafana
itself.

### Alert rules

`roles/monitoring/files/rules/node.yml`: InstanceDown, DiskSpaceLow, MemoryLow,
SystemdUnitFailed, and BackupTooOld (no successful restic run for 36 hours, from the
metrics the backups role writes into the textfile directory). It's copied, not templated,
because of all the `{{ $labels }}`.

## Test

`tests/monitoring.yml`:

- starts node_exporter by hand (no systemd in the container) and scrapes `/metrics`;
- `systemd-analyze verify` on the unit;
- `docker compose config` on the rendered stack;
- downloads promtool and amtool (same versions as the images, sha256 pinned) and runs
  `promtool check config`, `amtool check-config` and `promtool test rules` with
  `tests/files/node_rules_test.yml`.
