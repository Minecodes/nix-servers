---
id: "000010"
title: Provide Dedicated Cap Instance with Valkey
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

# Provide Dedicated Cap Instance with Valkey

`srv.cap` must run a dedicated Cap service bound to `127.0.0.1` on default port `11118`.
`srv.cap` must run a local Valkey store with a configurable memory cap for challenge state.
`srv.cap` must load `ADMIN_KEY` and `REDIS_URL` from a `sops-nix` runtime environment file.

Reason: A dedicated Cap instance isolates challenge state and serves both CAP-gate and form verification.

Test: Evaluate `srv.cap` and verify loopback bind address, Valkey memory limit, and `EnvironmentFile` path.
