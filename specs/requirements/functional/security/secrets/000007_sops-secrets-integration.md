---
id: "000007"
title: Integrate SOPS Secrets with Host SSH Age Key
kind: functional
status: approved
owner: Minecodes
updated: 2026-12-31
structures:
  - "000001"
implementation:
  - modules/secrets.nix
scope:
  - .
---

# Integrate SOPS Secrets with Host SSH Age Key

`srv.secrets` must configure `sops-nix` with YAML format (`defaultSopsFormat = "yaml"`).
`srv.secrets` must set `sops.age.sshKeyPaths` to `[ "/etc/ssh/ssh_host_ed25519_key" ]` to match the `deployment` secrets pattern.

Reason: Reusing host SSH Ed25519 keys simplifies secret decryption with the `Minecodes/secrets` flake.

Test: Evaluate `srv.secrets` and confirm `sops.defaultSopsFormat` equals `"yaml"` and `sops.age.sshKeyPaths` contains `/etc/ssh/ssh_host_ed25519_key`.
