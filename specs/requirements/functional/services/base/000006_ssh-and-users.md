---
id: "000006"
title: Harden Base SSH and Admin Access
kind: functional
status: approved
owner: Minecodes
updated: 2026-12-31
structures:
  - "000001"
implementation:
  - modules/base.nix
scope:
  - .
---

# Harden Base SSH and Admin Access

`srv.base` must enable the NixOS firewall and create admin user `thies` with SSH public-key authentication.
`srv.base` must disable SSH root login, password authentication, and keyboard-interactive authentication.

Reason: Key-only non-root access blocks brute-force SSH attacks across all servers.

Test: Evaluate `srv.base` and verify `PermitRootLogin = "no"`, `PasswordAuthentication = false`, and `KbdInteractiveAuthentication = false`.
