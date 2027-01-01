---
id: "000002"
title: Export Reusable NixOS Modules as Flake Outputs
kind: decision
status: approved
owner: Minecodes
updated: 2026-12-31
implementation:
  - flake.nix
scope:
  - .
---

# Export Reusable NixOS Modules as Flake Outputs

`nix-servers` must export composable NixOS modules as `nixosModules` flake outputs under the `srv.*` option namespace.

## Context

Multiple NixOS servers share core services, security defaults, and secret wiring.
Host repositories need a clean way to import only needed services.

## Decision

`nix-servers` must publish each reusable service module in `outputs.nixosModules`.
Each module must stay independent and expose typed configuration options.

## Alternatives

| Alternative | Cause to not choose it |
| --- | --- |
| Copy Nix files into each host repository. | Copies drift apart and duplicate bug fixes across hosts. |
| Maintain one monolithic repository without typed options. | Hosts cannot compose modules cleanly or version them separately. |

## Consequences

Each host flake imports only needed modules and sets host values declaratively.
Module changes require clear option names and backward-compatible updates across host flakes.

Reason: Flake module outputs prevent configuration drift across multiple servers.

Test: Inspect `flake.nix` and run `nix flake show` to confirm each `nixosModules` export exists.
