---
id: "000009"
title: Provide Caddy Reverse Proxy with GDPR and CAP-gate Snippets
kind: functional
status: approved
owner: Minecodes
updated: 2027-01-01
structures:
  - "000001"
implementation:
  - modules/caddy.nix
scope:
  - .
---

# Provide Caddy Reverse Proxy with GDPR and CAP-gate Snippets

`srv.caddy` must enable `services.caddy`, open TCP ports `80` and `443`, and export `(gdpr)` and `(gate)` snippets.
`(gdpr)` must strip `X-Forwarded-For`, `X-Real-IP`, `Forwarded`, `User-Agent`, `Referer`, `True-Client-IP`, and `Accept-Language`.
`(gate)` must proxy `/.cap/*` to CAP-gate and check `/.cap/check` via `forward_auth`.
`(gate)` must redirect HTTP `401` responses to `/.cap/?redir={uri}` with status `307` and strip the same headers as `(gdpr)`.
`srv.caddy` must disable virtual host HTTP access logs by default.

Reason: Shared Caddy snippets and disabled access logs enforce consistent bot protection and visitor privacy across virtual hosts.

Test: Run `caddy validate` on the generated Caddyfile and check `(gdpr)`, `(gate)`, and omitted access log blocks.
