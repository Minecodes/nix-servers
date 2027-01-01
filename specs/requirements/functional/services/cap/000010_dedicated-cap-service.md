---
id: "000010"
title: Provide Dedicated Cap Instance with Valkey
kind: functional
status: approved
owner: Minecodes
updated: 2027-01-01
structures:
  - "000001"
implementation:
  - modules/cap.nix
scope:
  - .
---

# Provide Dedicated Cap Instance with Valkey

`srv.cap` must run a dedicated Cap service bound to `127.0.0.1` on default port `11118`.
`srv.cap` must run a local Valkey store with a configurable memory cap for challenge state.
`srv.cap` must load `ADMIN_KEY` and `REDIS_URL` from a `sops-nix` runtime environment file.
`srv.cap` must set `ANALYTICS` to `off`, `CAP_UPDATE_CHECK` to `false`, and `CAP_ERROR_REPORTS` to `false`.
`srv.cap` must mount a read-only `CAP_SETTINGS_FILE` that disables analytics, update pings, error reports, and event maps.
`srv.cap` must disable disposable domain downloads and clear `ipHeader`, `countryHeader`, and `asnHeader` in `CAP_SETTINGS_FILE`.
`srv.cap` must enable local widget assets in `CAP_SETTINGS_FILE` with `autoUpdate` set to `false`.

Reason: A dedicated privacy-hardened Cap instance isolates challenge state and avoids visitor telemetry and external CDNs.

Test: Evaluate `srv.cap` and check the loopback bind, Valkey limit, environment variables, and `CAP_SETTINGS_FILE` JSON.
