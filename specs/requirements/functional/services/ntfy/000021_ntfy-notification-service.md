---
id: "000021"
title: Provide Declarative ntfy Notification Service Module
kind: functional
status: approved
owner: Minecodes
updated: 2027-01-02
structures:
  - "000001"
implementation:
  - modules/ntfy.nix
scope:
  - .
---

# Provide Declarative ntfy Notification Service Module

`srv.ntfy` must configure `services.ntfy-sh` on loopback `127.0.0.1` with configurable port `2586`.
`srv.ntfy` must require `baseUrl`, enable `behind-proxy`, and default `auth-default-access` to `"deny-all"`.
`srv.ntfy` must default `auth-file`, `cache-file`, `attachment-cache-dir`, and `web-push-file` under `/var/lib/ntfy-sh`.
`srv.ntfy` must support `authAccess`, `enableLogin`, `requireLogin`, `enableSignup`, `upstreamBaseUrl`, `enableWebPush`, and `extraSettings`.
`srv.ntfy` must load optional `environmentFile` via `systemd.services.ntfy-sh.serviceConfig.EnvironmentFile` for `NTFY_AUTH_USERS`, `NTFY_AUTH_TOKENS`, and VAPID secrets.

Reason: A reusable module provides declarative ntfy access control, loopback isolation, and runtime secret injection without store leaks.

Test: Evaluate `srv.ntfy` and check `listen-http`, `base-url`, `auth-default-access`, `auth-access`, `/var/lib/ntfy-sh` paths, and `EnvironmentFile`.
