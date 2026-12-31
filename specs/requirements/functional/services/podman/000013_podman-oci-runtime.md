---
id: "000013"
title: Provide Podman OCI Container Runtime Module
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

# Provide Podman OCI Container Runtime Module

`srv.podman` must enable `virtualisation.containers` and `virtualisation.podman` with `defaultNetwork.settings.dns_enabled = true`.
`srv.podman` must set `virtualisation.oci-containers.backend = "podman"`.
`srv.podman` must expose helper options to bind web containers strictly to `127.0.0.1`.

Reason: Hosts may need a lightweight OCI runtime for workloads that ship only as container images.

Test: Evaluate `srv.podman` and check Podman DNS settings, OCI backend selection, and loopback port bindings.
