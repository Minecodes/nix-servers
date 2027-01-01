---
id: "000019"
title: Provide Pocket ID OIDC Service Module
kind: functional
status: approved
owner: Minecodes
updated: 2027-01-01
structures:
  - "000001"
implementation:
  - modules/pocket-id.nix
scope:
  - .
---

# Provide Pocket ID OIDC Service Module

`srv.pocketId` must configure `services.pocket-id` on loopback `127.0.0.1` with configurable port `1411`.
`srv.pocketId` must require `appUrl`, set `TRUST_PROXY`, and disable telemetry via `ANALYTICS_DISABLED`.
`srv.pocketId` must load `ENCRYPTION_KEY` and optional extra secrets through `services.pocket-id.credentials`.
`srv.pocketId` must store SQLite state under `/var/lib/pocket-id` and merge `extraSettings` into `services.pocket-id.settings`.

Reason: A reusable module provides passkey-first OIDC identity with loopback isolation, disabled telemetry, and credential-file secrets.

Test: Evaluate `srv.pocketId` and check `HOST`, `PORT`, `APP_URL`, `TRUST_PROXY`, `ANALYTICS_DISABLED`, and `credentials`.
