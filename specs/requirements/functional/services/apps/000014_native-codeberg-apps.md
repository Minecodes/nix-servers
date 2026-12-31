---
id: "000014"
title: Provide Native Systemd Modules for Custom Codeberg Apps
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

# Provide Native Systemd Modules for Custom Codeberg Apps

`srv.apps.mcds`, `srv.apps.hilfe`, `srv.apps.api`, and `srv.apps.pics` must accept Nix packages built from Codeberg inputs.
Each app unit must bind to a configurable `127.0.0.1` port and load secrets via `EnvironmentFile`.
Each app unit must set `DynamicUser = true`, `NoNewPrivileges = true`, `PrivateTmp = true`, and `ProtectSystem = "strict"`.

Reason: Uniform systemd hardening isolates native web applications without container memory overhead.

Test: Evaluate each `srv.apps.*` unit and inspect its bind address, `EnvironmentFile`, and systemd security flags.
