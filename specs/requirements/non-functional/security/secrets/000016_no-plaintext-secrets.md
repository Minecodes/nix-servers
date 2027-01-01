---
id: "000016"
title: Keep All Secrets Out of Nix Store and Git
kind: non-functional
status: approved
owner: Minecodes
updated: 2026-12-31
structures:
  - "000001"
implementation:
  - modules/
scope:
  - .
---

# Keep All Secrets Out of Nix Store and Git

Reusable modules must not embed plaintext passwords, API tokens, or private keys in Nix expressions.
Modules must accept runtime secret paths supplied by `sops-nix` or systemd credentials.

Reason: Nix store paths are world-readable, so plaintext secrets expose credentials to local users and git history.

Test: Review module options and grep the repository for secret literals before merging any pull request.
