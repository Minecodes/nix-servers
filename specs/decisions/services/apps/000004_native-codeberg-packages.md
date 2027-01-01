---
id: "000004"
title: Run Go Apps Natively and Containerized Web Apps via Podman
kind: decision
status: approved
owner: Minecodes
updated: 2027-01-01
implementation:
  - modules/apps.nix
  - modules/podman.nix
scope:
  - .
---

# Run Go Apps Natively and Containerized Web Apps via Podman

`nix-servers` must run `api.mcds.moe` as a native NixOS service and run `mcds.moe`, `hilfe.thohme.de`, and `pics.mcds.moe` via Podman.

## Context

`mcds.moe`, `hilfe.thohme.de`, and `pics.mcds.moe` use JavaScript toolchains that lack reliable Nix lockfile hashes.
`api.mcds.moe` is a pure Go 1.25 application with `go.mod` and `go.sum` that supports deterministic `buildGoModule` builds.

## Decision

`nix-servers` must run `api.mcds.moe` as a hardened native systemd unit (`srv.apps.api`) with a deterministic `vendorHash`.
`nix-servers` must run `mcds.moe`, `hilfe.thohme.de`, and `pics.mcds.moe` as pinned Podman OCI containers via `srv.podman`.

## Alternatives

| Alternative | Cause to not choose it |
| --- | --- |
| Build JavaScript apps with Nix fixed-output derivations. | Outdated lockfiles and native addons break reproducible Nix builds. |
| Run every app including `api.mcds.moe` in Podman. | Go builds cleanly and deterministically with `buildGoModule` and lower overhead. |

## Consequences

Pinned Podman images decouple frontend builds from Nix lockfile drift while keeping runtime tags immutable.
`api.mcds.moe` stays reproducible in Nix without an extra container layer.

Reason: Deterministic Go builds work natively while Podman avoids fragile JavaScript Nix packaging.

Test: Check `srv.apps.api` runs natively via systemd and `srv.podman` supports `mcds.moe`, `hilfe.thohme.de`, and `pics.mcds.moe`.
