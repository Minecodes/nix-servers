# Native systemd module for deterministic Go Codeberg apps (spec 000004, 000005, 000014, 000015, 000016).
{ config, lib, ... }:

let
  cfg = config.srv.apps;

  appOptions = defaultPort: {
    enable = lib.mkEnableOption "native systemd service";

    package = lib.mkOption {
      type = lib.types.package;
      description = "Deterministic Nix package built from the application Codeberg repository.";
    };

    bindAddress = lib.mkOption {
      type = lib.types.str;
      default = "127.0.0.1";
      description = "Loopback address for the service listener.";
    };

    port = lib.mkOption {
      type = lib.types.port;
      default = defaultPort;
      description = "Loopback TCP port for the service listener.";
    };

    execStart = lib.mkOption {
      type = lib.types.nullOr lib.types.str;
      default = null;
      description = "Optional custom ExecStart command overriding package mainProgram.";
    };

    environment = lib.mkOption {
      type = lib.types.attrsOf lib.types.str;
      default = { };
      description = "Non-secret runtime environment variables.";
    };

    environmentFile = lib.mkOption {
      type = lib.types.nullOr lib.types.str;
      default = null;
      description = "Optional runtime secret environment file path (e.g. from sops-nix).";
    };
  };

  mkAppService = name: appCfg: lib.mkIf appCfg.enable {
    description = "${name} native web application service";
    wantedBy = [ "multi-user.target" ];
    after = [ "network.target" ];

    environment = {
      HOST = appCfg.bindAddress;
      PORT = toString appCfg.port;
    } // appCfg.environment;

    serviceConfig = lib.mkMerge [
      {
        ExecStart =
          if appCfg.execStart != null then
            appCfg.execStart
          else
            lib.getExe appCfg.package;
        DynamicUser = true;
        NoNewPrivileges = true;
        PrivateTmp = true;
        ProtectSystem = "strict";
        ProtectHome = true;
        Restart = "on-failure";
      }
      (lib.mkIf (appCfg.environmentFile != null) {
        EnvironmentFile = appCfg.environmentFile;
      })
    ];
  };
in
{
  options.srv.apps = {
    api = appOptions 3000;
  };

  config = {
    systemd.services = {
      api = mkAppService "api.mcds.moe" cfg.api;
    };
  };
}
