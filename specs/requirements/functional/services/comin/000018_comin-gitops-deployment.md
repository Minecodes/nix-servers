---
id: "000018"
title: Provide Comin GitOps Pull Deployment Module
kind: functional
status: approved
owner: Minecodes
updated: 2027-01-01
structures:
  - "000001"
implementation:
  - modules/comin.nix
scope:
  - .
---

# Provide Comin GitOps Pull Deployment Module

`srv.comin` must enable `services.comin` with configurable remote URL, branch, operation, and poll period.
`srv.comin` must bind the `comin` exporter to `127.0.0.1` and keep `openFirewall` set to `false`.
`srv.comin` must set `GIT_SSH_COMMAND` on `systemd.services.comin` when a user sets `sshKeyFile`.

Reason: Pull-based GitOps deploys merged flake commits automatically without inbound CI SSH access.

Test: Evaluate `srv.comin` and check remote settings, loopback exporter bind, and `GIT_SSH_COMMAND`.
