---
id: "000015"
title: Bind Internal Service Backends to Loopback Only
kind: non-functional
status: approved
owner: Minecodes
updated: 2026-12-31
structures:
  - "000001"
implementation:
  - modules/cap.nix
  - modules/cap-gate.nix
  - modules/stalwart.nix
  - modules/podman.nix
  - modules/apps.nix
scope:
  - .
---

# Bind Internal Service Backends to Loopback Only

Internal web and store backends must bind only to `127.0.0.1` or Unix sockets.
This rule covers Cap, Valkey, CAP-gate, Stalwart HTTP/JMAP, Podman web apps, and `srv.apps.*`.
These internal backends must not open public firewall ports.

Reason: Loopback-only bindings force external web traffic through Caddy TLS termination and bot protection.

Test: Inspect module listener configs and verify `networking.firewall.allowedTCPPorts` omits internal backend ports.
