---
id: "000005"
title: Namespace Reusable Options Under srv
kind: convention
status: approved
owner: Minecodes
updated: 2026-12-31
implementation:
  - modules/
scope:
  - .
---

# Namespace Reusable Options Under srv

Every reusable module must define typed NixOS options under `srv.<category>.<name>` with `lib.mkEnableOption`.
Option definitions must specify explicit types and safe default values.

Reason: A consistent option prefix avoids collisions with upstream `services.*` options and keeps host configs readable.

Test: Evaluate each module and verify all declared options live under `options.srv` with an `enable` toggle.
