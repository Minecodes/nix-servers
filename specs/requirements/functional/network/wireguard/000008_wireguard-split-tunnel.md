---
id: "000008"
title: Provide WireGuard Hub and Split-Tunnel Forwarding
kind: functional
status: approved
owner: Minecodes
updated: 2027-01-01
structures:
  - "000001"
implementation:
  - modules/wireguard.nix
scope:
  - .
---

# Provide WireGuard Hub and Split-Tunnel Forwarding

`srv.wireguard` must configure interface `wg0` on configurable UDP port `51820` and load its private key from `sops-nix`.
`srv.wireguard` must enable IPv4 and IPv6 kernel forwarding and permit `wg0`-to-`wg0` traffic via `iptables` and `ip6tables`.
This rule must allow split-tunnel peer links, including KDE Connect ports `1714-1764`, and reverse tunnels.

Reason: Peers behind NAT need server-mediated WireGuard forwarding for KDE Connect and reverse-tunnel routing.

Test: Evaluate `srv.wireguard` and verify `wg0`, `privateKeyFile`, `ip_forward`, `forwarding`, `iptables`, and `ip6tables` rules.
