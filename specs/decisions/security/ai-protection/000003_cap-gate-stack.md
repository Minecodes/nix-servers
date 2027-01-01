---
id: "000003"
title: Use CAP-gate and Dedicated Cap for AI Protection
kind: decision
status: approved
owner: Minecodes
updated: 2026-12-31
implementation:
  - modules/cap.nix
  - modules/cap-gate.nix
scope:
  - .
---

# Use CAP-gate and Dedicated Cap for AI Protection

`nix-servers` must provide CAP-gate and a dedicated Cap backend backed by Valkey for AI scraper protection.

## Context

Public web routes face automated AI scrapers and bots.
Contact forms on `hilfe.thohme.de` also need privacy-friendly spam protection without third-party trackers.

## Decision

`nix-servers` must supply separate `srv.cap` and `srv.capGate` modules.
One dedicated Cap instance must serve both CAP-gate route checks and application form challenges.

## Alternatives

| Alternative | Cause to not choose it |
| --- | --- |
| Native `services.anubis` module. | Anubis does not double as the CAPTCHA backend for web forms. |
| `go-away` reverse proxy. | `go-away` adds a second stack instead of reusing Cap. |
| External CAPTCHA providers. | External services leak visitor data and break self-hosting goals. |

## Consequences

Operators maintain one proof-of-work backend for both bot protection and form verification.
Both services require Valkey state management and secret rotation via `sops-nix`.

Reason: A unified Cap stack protects routes and forms without third-party tracking.

Test: Check that `srv.cap` and `srv.capGate` exist and integrate with Caddy `(gate)`.
