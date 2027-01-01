---
id: "000017"
title: Update Flake Lock via Scheduled GitHub Action
kind: workflow
status: approved
owner: Minecodes
updated: 2027-01-01
implementation:
  - .github/workflows/flake-update.yml
scope:
  - .github/workflows
---

# Update Flake Lock via Scheduled GitHub Action

`.github/workflows/flake-update.yml` must run daily at `06:00` UTC and on `workflow_dispatch`.
The workflow must run `nix flake update` to refresh `flake.lock`.
The workflow must open or update a pull request with `peter-evans/create-pull-request` when `flake.lock` changes.
The workflow must not push directly to `main`.

Reason: Daily pull requests keep `nixpkgs` current so a reviewer approves each update before merge.

Test: Check `.github/workflows/flake-update.yml` for the `0 6 * * *` schedule, `nix flake update`, and pull request creation.
