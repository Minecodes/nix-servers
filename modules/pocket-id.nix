# Pocket ID passkey-first OIDC identity provider module (spec 000005, 000015, 000016, 000019).
{ config, lib, pkgs, ... }:

let
  cfg = config.srv.pocketId;
in
{
  options.srv.pocketId = {
    enable = lib.mkEnableOption "Pocket ID passkey-first OIDC identity provider";

    package = lib.mkOption {
      type = lib.types.package;
      default = pkgs.pocket-id;
      defaultText = lib.literalExpression "pkgs.pocket-id";
      description = "Pocket ID package to run with services.pocket-id.";
    };

    appUrl = lib.mkOption {
      type = lib.types.str;
      description = "Public HTTPS base URL where Pocket ID is served (APP_URL).";
    };

    port = lib.mkOption {
      type = lib.types.port;
      default = 1411;
      description = "Loopback TCP port for Pocket ID behind Caddy.";
    };

    trustProxy = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Whether Pocket ID trusts proxy headers such as X-Forwarded-For.";
    };

    analyticsDisabled = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Disable Pocket ID anonymous telemetry heartbeat.";
    };

    dataDir = lib.mkOption {
      type = lib.types.path;
      default = "/var/lib/pocket-id";
      description = "Directory for Pocket ID SQLite database and persistent state.";
    };

    encryptionKeyFile = lib.mkOption {
      type = lib.types.path;
      description = "Path to the ENCRYPTION_KEY secret file (e.g. from sops-nix), loaded via systemd credentials.";
    };

    credentials = lib.mkOption {
      type = lib.types.attrsOf lib.types.path;
      default = { };
      description = "Additional credential files passed to services.pocket-id.credentials.";
    };

    extraSettings = lib.mkOption {
      type = lib.types.attrsOf lib.types.anything;
      default = { };
      description = "Additional environment settings merged into services.pocket-id.settings.";
    };
  };

  config = lib.mkIf cfg.enable {
    services.pocket-id = {
      enable = true;
      package = cfg.package;
      dataDir = cfg.dataDir;
      credentials = lib.mkMerge [
        cfg.credentials
        { ENCRYPTION_KEY = cfg.encryptionKeyFile; }
      ];
      settings = lib.mkMerge [
        {
          APP_URL = cfg.appUrl;
          HOST = "127.0.0.1";
          PORT = cfg.port;
          TRUST_PROXY = cfg.trustProxy;
          ANALYTICS_DISABLED = cfg.analyticsDisabled;
        }
        cfg.extraSettings
      ];
    };
  };
}
