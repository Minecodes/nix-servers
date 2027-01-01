---
id: "000020"
title: Provide Multi-Instance Tinyauth Forward-Auth Module
kind: functional
status: approved
owner: Minecodes
updated: 2027-01-01
structures:
  - "000001"
implementation:
  - modules/tinyauth.nix
scope:
  - .
---

# Provide Multi-Instance Tinyauth Forward-Auth Module

`srv.tinyauth.instances.<name>` must run one hardened `pkgs.tinyauth` systemd service per instance bound strictly to `127.0.0.1`.
Each instance must require `appUrl`, `port`, and `environmentFile`.
Each instance must store SQLite state under `/var/lib/tinyauth/<name>`.
Each instance must set `ANALYTICS_ENABLED=false`, `LABELPROVIDER=none`, and `AUTH_TRUSTEDPROXIES=127.0.0.1/32,::1/128`.
Each instance must support OIDC provider settings with `groups` scope and default `autoRedirect` to `"pocketid"` when that provider exists.
Each instance must merge per-app `CONFIG_DOMAIN`, `OAUTH_GROUPS`, `IP_BYPASS`, and `PATH_ALLOW` rules from `apps` and `srv.caddy.routes`.
When `srv.caddy.enable` and `manageCaddyHost` are true, each instance must register its `appUrl` host in Caddy and keep `X-Forwarded-For`.
Evaluation must fail through `assertions` when two instances share a TCP port or root domain.

Reason: Per-domain loopback Tinyauth instances isolate OIDC cookies across root domains and keep group rules synchronized with Caddy routes.

Test: Evaluate `srv.tinyauth.instances` assertions, systemd unit hardening, generated `TINYAUTH_*` environment files, and auto-registered Caddy auth hosts.
