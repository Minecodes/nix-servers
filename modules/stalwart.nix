# Stalwart mail server module with RocksDB and dual-stack listeners (spec 000005, 000012, 000015, 000016).
{ config, lib, ... }:

let
  cfg = config.srv.stalwart;
in
{
  options.srv.stalwart = {
    enable = lib.mkEnableOption "Stalwart mail server with RocksDB storage, JMAP, and webadmin";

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
      openFirewall = false;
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

          storage = {
            data = "rocksdb";
            blob = "rocksdb";
            fts = "rocksdb";
            lookup = "rocksdb";
          };
        }
        (lib.mkIf (cfg.certFile != null && cfg.keyFile != null) {
          certificate.default = {
            cert = "file://${cfg.certFile}";
            private-key = "file://${cfg.keyFile}";
          };
        })
        cfg.extraSettings
      ];
    };
  };
}
