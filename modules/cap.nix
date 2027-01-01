# Dedicated Cap proof-of-work service backed by local Valkey (spec 000003, 000005, 000010, 000015, 000016).
{ config, lib, pkgs, ... }:

let
  cfg = config.srv.cap;

  settingsFile = pkgs.writeText "cap-settings.json" (builtins.toJSON {
    cap = "settings";
    settings = {
      headers = {
        ipHeader = "";
        countryHeader = "";
        asnHeader = "";
      };
      analytics = {
        ipMode = "none";
        logChallenges = cfg.analytics.logChallenges;
        retentionDays = cfg.analytics.retentionDays;
        anonymizeDays = 0;
      };
      server = {
        eventMap = false;
        disposableUpdates = false;
      };
      updateCheck = {
        enabled = false;
        errorReports = false;
        sidebar = false;
      };
      assets = {
        enabled = cfg.selfHostAssets;
        autoUpdate = false;
      };
    };
  });
in
{
  options.srv.cap = {
    enable = lib.mkEnableOption "dedicated Cap instance with loopback Valkey store";

    image = lib.mkOption {
      type = lib.types.str;
      default = "docker.io/tiago2/cap:latest";
      description = "OCI image reference for the Cap server container.";
    };

    port = lib.mkOption {
      type = lib.types.port;
      default = 11118;
      description = "Loopback TCP port for the Cap HTTP server.";
    };

    valkeyPort = lib.mkOption {
      type = lib.types.port;
      default = 6379;
      description = "Loopback TCP port for the dedicated Valkey instance.";
    };

    valkeyMaxMemory = lib.mkOption {
      type = lib.types.str;
      default = "128mb";
      description = "Maximum memory cap passed to Valkey.";
    };

    dataDir = lib.mkOption {
      type = lib.types.str;
      default = "/var/lib/cap";
      description = "Host directory mounted at /usr/src/app/data for Cap persistent state.";
    };

    environmentFile = lib.mkOption {
      type = lib.types.nullOr lib.types.str;
      default = null;
      description = "Runtime environment file containing ADMIN_KEY and REDIS_URL (e.g. from sops-nix).";
    };

    selfHostAssets = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Serve Cap widget and WASM assets locally from Cap with autoUpdate disabled.";
    };

    analytics = {
      backend = lib.mkOption {
        type = lib.types.enum [ "off" "duckdb" "redis" ];
        default = "off";
        description = "Cap analytics storage backend (ANALYTICS environment variable).";
      };

      retentionDays = lib.mkOption {
        type = lib.types.ints.between 0 3650;
        default = 30;
        description = "Number of days to retain Cap analytics events (0 keeps events forever).";
      };

      logChallenges = lib.mkOption {
        type = lib.types.bool;
        default = false;
        description = "Record every individual challenge shown in Cap analytics.";
      };
    };
  };

  config = lib.mkIf cfg.enable {
    srv.podman.enable = true;

    services.redis = {
      package = pkgs.valkey;
      servers.cap = {
        enable = true;
        bind = "127.0.0.1";
        port = cfg.valkeyPort;
        settings = {
          maxmemory = cfg.valkeyMaxMemory;
          maxmemory-policy = "noeviction";
        };
      };
    };

    systemd.tmpfiles.rules = [
      "d ${cfg.dataDir} 0750 1000 1000 -"
      "Z ${cfg.dataDir} 0750 1000 1000 -"
    ];

    virtualisation.oci-containers.containers.cap = {
      image = cfg.image;
      autoStart = true;
      extraOptions = [ "--network=host" ];
      volumes = [
        "${cfg.dataDir}:/usr/src/app/data"
        "${settingsFile}:/etc/cap/settings.json:ro"
      ];
      environment = {
        HOST = "127.0.0.1";
        PORT = toString cfg.port;
        SERVER_HOSTNAME = "127.0.0.1";
        SERVER_PORT = toString cfg.port;
        REDIS_URL = "redis://127.0.0.1:${toString cfg.valkeyPort}";
        VALKEY_URL = "redis://127.0.0.1:${toString cfg.valkeyPort}";
        DATA_DIR = "/usr/src/app/data";
        ANALYTICS = cfg.analytics.backend;
        CAP_UPDATE_CHECK = "false";
        CAP_ERROR_REPORTS = "false";
        CAP_SETTINGS_FILE = "/etc/cap/settings.json";
      };
      environmentFiles = lib.optional (cfg.environmentFile != null) cfg.environmentFile;
    };

    systemd.services.podman-cap = {
      after = [ "network.target" "redis-cap.service" ];
      wants = [ "redis-cap.service" ];
    };
  };
}
