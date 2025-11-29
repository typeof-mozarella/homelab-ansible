# firewall

nftables with a default-drop input chain. Forward and output are left open.

## Variables

| Variable | Default | Notes |
|---|---|---|
| `firewall_ssh_port` | `22` | always open, keep in sync with `sshd_port` |
| `firewall_allowed_tcp_ports` | `[]` | open to everyone (80/443 for caddy) |
| `firewall_allowed_udp_ports` | `[]` | e.g. wireguard |
| `firewall_allow_icmp` | `true` | ICMPv6 is always allowed, IPv6 breaks without it |
| `firewall_lan_networks` | `[]` | v4 and v6 mixed, split into two sets |
| `firewall_lan_tcp_ports` / `firewall_lan_udp_ports` | `[]` | only reachable from `firewall_lan_networks` |
| `firewall_docker_bridge_tcp_ports` | `[]` | host ports containers may reach (node_exporter for prometheus) |
| `firewall_validate` | `true` | `nft -c` before installing the ruleset |
| `firewall_manage_service` | systemd present | enable/reload `nftables.service` |

## Docker

- Containers reaching a port on the host come in through `docker0` or `br-*` and go through
  the **input** chain, so they need `firewall_docker_bridge_tcp_ports`.
- Published container ports (`-p 8080:80`) don't go through input at all, they are DNAT'ed
  and forwarded. Bind them to `127.0.0.1` and put caddy in front, the monitoring stack
  does that.

## Testing without CAP_NET_ADMIN

`nft -c` needs `CAP_NET_ADMIN` even in check mode, which the test container doesn't have,
so the role's own validation is off in `tests/firewall.yml`. The verify step runs
`nft -c` on a copy with `flush ruleset` in front: then nft doesn't need to read the
kernel's ruleset, parses and evaluates the whole file and only fails at the final commit
with `Operation not permitted`. Any other error is a real one.
