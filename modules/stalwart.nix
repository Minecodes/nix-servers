# Stalwart mail server module with RocksDB and dual-stack listeners (spec 000005, 000012, 000015, 000016).
{ config, lib, pkgs, ... }:

let
  cfg = config.srv.stalwart;
in
{
  options.srv.stalwart = {
    enable = lib.mkEnableOption "Stalwart mail server with RocksDB storage, JMAP, and webadmin";

    package = lib.mkOption {
      type = lib.types.package;
      default = pkgs.stalwart_0_15;
      defaultText = lib.literalExpression "pkgs.stalwart_0_15";
      description = "Stalwart package to run with services.stalwart.";
    };

    stateVersion = lib.mkOption {
      type = lib.types.str;
      default = "26.05";
      description = "State version passed to services.stalwart.stateVersion.";
    };

    hostname = lib.mkOption {
      type = lib.types.str;
      description = "Server FQDN matching reverse DNS for SMTP.";
    };

    httpPort = lib.mkOption {
      type = lib.types.port;
      default = 8080;
      description = "Loopback TCP port for HTTP, JMAP, and webadmin behind Caddy.";
    };

    certFile = lib.mkOption {
      type = lib.types.nullOr lib.types.str;
      default = null;
      description = "Optional TLS certificate chain file path.";
    };

    keyFile = lib.mkOption {
      type = lib.types.nullOr lib.types.str;
      default = null;
      description = "Optional TLS private key file path.";
    };

    credentials = lib.mkOption {
      type = lib.types.attrsOf lib.types.path;
      default = { };
      description = "Systemd credential files passed to services.stalwart.credentials.";
    };

    fallbackAdminUser = lib.mkOption {
      type = lib.types.str;
      default = "admin";
      description = "Username for Stalwart fallback administrator account.";
    };

    fallbackAdminSecretFile = lib.mkOption {
      type = lib.types.nullOr lib.types.path;
      default = null;
      description = "Secret file path (e.g. from sops-nix) loaded via LoadCredential for fallback-admin.";
    };

    extraSettings = lib.mkOption {
      type = lib.types.attrsOf lib.types.anything;
      default = { };
      description = "Additional settings merged into services.stalwart.settings.";
    };

    openFirewall = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Whether to open public SMTP, SMTPS, Submission, and IMAPS ports.";
    };
  };

  config = lib.mkIf cfg.enable {
    networking.firewall.allowedTCPPorts = lib.mkIf cfg.openFirewall [ 25 465 587 993 ];

    services.stalwart = {
      enable = true;
      package = cfg.package;
      stateVersion = cfg.stateVersion;
      openFirewall = false;
      credentials = lib.mkMerge [
        cfg.credentials
        (lib.mkIf (cfg.fallbackAdminSecretFile != null) {
          fallback-admin-secret = cfg.fallbackAdminSecretFile;
        })
      ];
      settings = lib.mkMerge [
        {
          server = {
            hostname = cfg.hostname;
            listener = {
              smtp = {
                bind = [ "[::]:25" ];
                protocol = "smtp";
              };
              smtps = {
                bind = [ "[::]:465" ];
                protocol = "smtp";
                tls.implicit = true;
              };
              submission = {
                bind = [ "[::]:587" ];
                protocol = "smtp";
              };
              imaps = {
                bind = [ "[::]:993" ];
                protocol = "imap";
                tls.implicit = true;
              };
              http = {
                bind = [ "127.0.0.1:${toString cfg.httpPort}" ];
                protocol = "http";
              };
            };
          };

          store.db = {
            type = "rocksdb";
            path = "${config.services.stalwart.dataDir}/db";
            compression = "lz4";
          };

          storage = {
            data = "db";
            blob = "db";
            fts = "db";
            lookup = "db";
            directory = "internal";
          };

          directory.internal = {
            type = "internal";
            store = "db";
          };
        }
        (lib.mkIf (cfg.fallbackAdminSecretFile != null) {
          authentication.fallback-admin = {
            user = cfg.fallbackAdminUser;
            secret = "%{file:/run/credentials/stalwart.service/fallback-admin-secret}%";
          };
        })
        (lib.mkIf (cfg.certFile != null && cfg.keyFile != null) {
          certificate.default = {
            cert = "%{file:${cfg.certFile}}%";
            private-key = "%{file:${cfg.keyFile}}%";
          };
          server.tls = {
            certificate = "default";
            enable = true;
          };
        })
        cfg.extraSettings
      ];
    };
  };
}
