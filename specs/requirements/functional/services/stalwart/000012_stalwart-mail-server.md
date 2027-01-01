---
id: "000012"
title: Provide Stalwart Mail Module with RocksDB and JMAP
kind: functional
status: approved
owner: Minecodes
updated: 2027-01-01
structures:
  - "000001"
implementation:
  - modules/stalwart.nix
scope:
  - .
---

# Provide Stalwart Mail Module with RocksDB and JMAP

`srv.stalwart` must configure `services.stalwart` with RocksDB storage for `data`, `blob`, `fts`, and `lookup`.
`srv.stalwart` must expose a `hostname` option that matches the server reverse DNS record for SMTP.
`srv.stalwart` must bind dual-stack `[::]` listeners for SMTP (`25`), SMTPS (`465`), Submission (`587`), and IMAPS (`993`).
`srv.stalwart` must bind HTTP, JMAP, and webadmin to `127.0.0.1:8080` by default for Caddy proxying.
`srv.stalwart` must accept TLS certificate paths and load credentials from `sops-nix` or systemd credential files.

Reason: Built-in RocksDB avoids an external database server while keeping mail admin and JMAP behind Caddy TLS.

Test: Evaluate `srv.stalwart` and verify `hostname`, RocksDB backends, `[::]` listener ports, loopback HTTP bind, and credential paths.
