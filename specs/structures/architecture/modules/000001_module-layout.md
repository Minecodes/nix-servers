---
id: "000001"
title: Reusable NixOS Server Module Layout
kind: structure
status: approved
owner: Minecodes
updated: 2027-01-02
diagram: component
implementation:
  - flake.nix
  - modules/base.nix
  - modules/secrets.nix
  - modules/wireguard.nix
  - modules/caddy.nix
  - modules/cap.nix
  - modules/cap-gate.nix
  - modules/stalwart.nix
  - modules/podman.nix
  - modules/apps.nix
  - modules/comin.nix
  - modules/pocket-id.nix
  - modules/ntfy.nix
scope:
  - .
---

# Reusable NixOS Server Module Layout

`nix-servers` must export the reusable NixOS modules and external inputs shown in the diagram.

## Diagram

```mermaid
flowchart TD
  Nixpkgs["nixpkgs"]
  SopsNix["sops-nix"]
  SecretsFlake["Minecodes/secrets"]
  CodebergRepos["Codeberg app repos"]

  FlakeOutputs["nix-servers nixosModules"]

  BaseModule["srv.base"]
  SecretsModule["srv.secrets"]
  WireguardModule["srv.wireguard"]
  CaddyModule["srv.caddy"]
  CapModule["srv.cap"]
  CapGateModule["srv.capGate"]
  StalwartModule["srv.stalwart"]
  PodmanModule["srv.podman"]
  NativeAppsModule["srv.apps"]
  CominModule["srv.comin"]
  PocketIdModule["srv.pocketId"]
  NtfyModule["srv.ntfy"]

  Nixpkgs --> FlakeOutputs
  SopsNix --> SecretsModule
  SecretsFlake --> SecretsModule
  CodebergRepos --> NativeAppsModule

  FlakeOutputs -->|exports| BaseModule
  FlakeOutputs -->|exports| SecretsModule
  FlakeOutputs -->|exports| WireguardModule
  FlakeOutputs -->|exports| CaddyModule
  FlakeOutputs -->|exports| CapModule
  FlakeOutputs -->|exports| CapGateModule
  FlakeOutputs -->|exports| StalwartModule
  FlakeOutputs -->|exports| PodmanModule
  FlakeOutputs -->|exports| NativeAppsModule
  FlakeOutputs -->|exports| CominModule
  FlakeOutputs -->|exports| PocketIdModule
  FlakeOutputs -->|exports| NtfyModule

  SecretsModule -->|keys| WireguardModule
  SecretsModule -->|env files| CapModule
  SecretsModule -->|env files| CapGateModule
  SecretsModule -->|credentials| StalwartModule
  SecretsModule -->|env files| NativeAppsModule
  SecretsModule -->|credentials| PocketIdModule
  SecretsModule -->|env files| NtfyModule
  CapModule -->|challenge API| CapGateModule
  CapGateModule -->|forward_auth| CaddyModule
```

## Elements

| Element | Path | Meaning |
| --- | --- | --- |
| `FlakeOutputs` | `flake.nix` | Flake output set that exports all reusable NixOS modules. |
| `BaseModule` | `modules/base.nix` | Module for firewall, SSH hardening, and admin user setup. |
| `SecretsModule` | `modules/secrets.nix` | Module that configures `sops-nix` and host age key paths. |
| `WireguardModule` | `modules/wireguard.nix` | Module for the `wg0` hub, peers, and forwarding rules. |
| `CaddyModule` | `modules/caddy.nix` | Module for Caddy reverse proxy and reusable snippets. |
| `CapModule` | `modules/cap.nix` | Module for the dedicated Cap service and Valkey store. |
| `CapGateModule` | `modules/cap-gate.nix` | Module for the CAP-gate forward-auth verification service. |
| `StalwartModule` | `modules/stalwart.nix` | Module for the Stalwart mail server with RocksDB storage. |
| `PodmanModule` | `modules/podman.nix` | Module for the Podman OCI container runtime. |
| `NativeAppsModule` | `modules/apps.nix` | Module group for native Codeberg web application services. |
| `CominModule` | `modules/comin.nix` | Module for comin GitOps pull-based NixOS deployment. |
| `PocketIdModule` | `modules/pocket-id.nix` | Module for the Pocket ID passkey OIDC identity provider. |
| `NtfyModule` | `modules/ntfy.nix` | Module for the declarative ntfy push notification server. |
| `Nixpkgs` | - | External `nixpkgs` flake input that supplies base packages. |
| `SopsNix` | - | External `sops-nix` flake input that decrypts runtime secrets. |
| `SecretsFlake` | - | External encrypted secrets repository shared across servers. |
| `CodebergRepos` | - | External Codeberg repositories that hold custom app source code. |

Reason: One component map keeps module boundaries clear across all host flakes.

Test: Review `flake.nix` and module exports against every element row in this diagram.
