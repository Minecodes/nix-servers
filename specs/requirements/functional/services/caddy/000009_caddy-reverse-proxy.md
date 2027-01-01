---
id: "000009"
title: Provide Caddy Reverse Proxy with GDPR, CAP-gate, and Declarative Routes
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

# Provide Caddy Reverse Proxy with GDPR, CAP-gate, and Declarative Routes

`srv.caddy` must enable `services.caddy`, open TCP ports `80` and `443`, and export `(gdpr)` and `(gate)` snippets.
`(gdpr)` must strip `X-Forwarded-For`, `X-Real-IP`, `Forwarded`, `User-Agent`, `Referer`, `True-Client-IP`, and `Accept-Language`.
`(gate)` must proxy `/.cap/*` to CAP-gate and check `/.cap/check` via `forward_auth`.
`(gate)` must redirect HTTP `401` responses to `/.cap/?redir={uri}` with status `307` and strip the same headers as `(gdpr)`.
`srv.caddy` must disable virtual host HTTP access logs by default.
`srv.caddy.routes.<domain>` must accept either a WireGuard `peer` name with `port` or a direct `upstream` URL.
Each route must support `mode` values `direct`, `gdpr`, `gate`, and `tinyauth`, plus `scheme`, `insecureTls`, and `dialTimeout`.
Each route must default `dialTimeout` to `5s` on HTTP transports so offline peers fail fast.
A `tinyauth` route must clear client `Remote-User`, `Remote-Groups`, `Remote-Name`, and `Remote-Email` headers before `forward_auth`.
A `tinyauth` route must call `/api/auth/caddy` on its Tinyauth instance and copy those four headers to the upstream.
Evaluation must fail through `assertions` when a route references an unknown WireGuard `peer` name.
Evaluation must fail through `assertions` when a `tinyauth` route has no Tinyauth instance for its root domain.

Reason: Shared snippets, typed routes, fast dial timeouts, and compile-time assertions keep reverse-proxy and auth rules consistent and reliable.

Test: Evaluate NixOS assertions and run `caddy validate` on generated routes, snippets, timeouts, and Tinyauth `forward_auth` blocks.
