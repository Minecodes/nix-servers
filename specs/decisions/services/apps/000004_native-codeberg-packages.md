---
id: "000004"
title: Package Custom Web Apps as Native NixOS Services
kind: decision
status: approved
owner: Minecodes
updated: 2026-12-31
implementation: null
scope:
  - .
---

# Package Custom Web Apps as Native NixOS Services

`nix-servers` must run custom Codeberg applications as native Nix-built systemd services instead of containers.

## Context

Custom applications (`mcds.moe`, `hilfe.thohme.de`, `api.mcds.moe`, and `pics.mcds.moe`) live in Codeberg repositories.
Small VPS hosts have limited memory for container runtimes and duplicate base images.

## Decision

`nix-servers` must define native systemd service modules that accept Nix packages built from Codeberg inputs.
Each unit must run with strict systemd sandboxing and loopback-only binding.

## Alternatives

| Alternative | Cause to not choose it |
| --- | --- |
| Podman OCI containers. | Container layers consume extra RAM and disk on small VPS hosts. |
| Reverse-proxy apps from another host over WireGuard. | Remote hosting adds failure points and cross-host latency. |

## Consequences

Native services lower memory overhead and let NixOS enforce uniform systemd hardening.
Operators must maintain Nix package derivations whenever upstream app builds change.

Reason: Native NixOS units reduce resource usage and improve process isolation.

Test: Confirm `srv.apps.mcds`, `srv.apps.hilfe`, `srv.apps.api`, and `srv.apps.pics` run as systemd units without OCI images.
