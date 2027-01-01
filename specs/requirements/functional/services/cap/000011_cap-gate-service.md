---
id: "000011"
title: Provide CAP-gate Forward-Auth Service
kind: functional
status: approved
owner: Minecodes
updated: 2027-01-01
structures:
  - "000001"
implementation:
  - modules/cap-gate.nix
scope:
  - .
---

# Provide CAP-gate Forward-Auth Service

`srv.capGate` must run `ghcr.io/tiagozip/cap-gate` via Podman bound to `127.0.0.1` on default port `11115`.
`srv.capGate` must set `TARGET` to a single space so CAP-gate runs in check-only forward-auth mode.
`srv.capGate` must connect to `CAP_ENDPOINT` and load `CAP_GATE_SECRET` and `CAP_SECRET` from a `sops-nix` environment file.
`srv.capGate` must set `CAP_GATE_EVENTS` to `false` by default and support `CAP_MAZE` and `CAP_MAZE_DENIED` options.
`srv.capGate` must support an optional `policy` attribute set mounted read-only as `CAP_POLICY`.
`srv.capGate` must serve `/.cap/*` challenge routes and the `/.cap/check` forward-auth endpoint.

Reason: Caddy depends on a privacy-hardened local forward-auth verifier to gate protected domains against AI scrapers.

Test: Evaluate `srv.capGate` and check loopback port `11115`, `TARGET`, `CAP_ENDPOINT`, `CAP_GATE_EVENTS`, `CAP_POLICY`, and `environmentFiles`.
