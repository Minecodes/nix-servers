---
id: "000011"
title: Provide CAP-gate Forward-Auth Service
kind: functional
status: approved
owner: Minecodes
updated: 2026-12-31
structures:
  - "000001"
implementation: null
scope:
  - .
---

# Provide CAP-gate Forward-Auth Service

`srv.capGate` must run CAP-gate bound to `127.0.0.1` on default port `11115`.
`srv.capGate` must connect to the configured `srv.cap` endpoint using runtime credentials from `sops-nix`.
`srv.capGate` must serve `/.cap/*` challenge routes and the `/.cap/check` forward-auth endpoint.

Reason: Caddy depends on a local forward-auth verifier to gate protected domains against AI scrapers.

Test: Evaluate `srv.capGate` and verify loopback port `11115`, Cap endpoint configuration, and `sops-nix` secret path.
