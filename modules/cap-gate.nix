# CAP-gate forward-auth verification service (spec 000003, 000005, 000011, 000015, 000016).
{ config, lib, pkgs, ... }:

let
  cfg = config.srv.capGate;

  policyFile =
    if cfg.policy != null then
      pkgs.writeText "cap-gate-policy.json" (builtins.toJSON cfg.policy)
    else
      null;
in
{
  options.srv.capGate = {
    enable = lib.mkEnableOption "CAP-gate forward-auth service for Caddy (gate)";

    image = lib.mkOption {
      type = lib.types.str;
      default = "ghcr.io/tiagozip/cap-gate:latest";
      description = "OCI image reference for the CAP-gate container.";
    };

    port = lib.mkOption {
      type = lib.types.port;
      default = 11115;
      description = "Loopback TCP port for CAP-gate.";
    };

    capEndpoint = lib.mkOption {
      type = lib.types.nullOr lib.types.str;
      default = null;
      description = "Public Cap site-key endpoint URL (e.g. https://cap.mcds.moe/<site-key>/).";
    };

    events = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = "Send visitor gate decision events to Cap (disabled by default for GDPR).";
    };

    maze = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = "Enable the CAP-gate anti-scraper Maze.";
    };

    mazeDenied = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = "Send denied clients into the CAP-gate Maze instead of returning 403.";
    };

    policy = lib.mkOption {
      type = lib.types.nullOr (lib.types.attrsOf lib.types.anything);
      default = null;
      description = "Optional Cap Gate policy document mounted read-only as CAP_POLICY (/etc/cap-gate/policy.json).";
    };

    environmentFile = lib.mkOption {
      type = lib.types.nullOr lib.types.str;
      default = null;
      description = "Runtime environment file containing CAP_GATE_SECRET and CAP_SECRET (e.g. from sops-nix).";
    };

    extraEnvironment = lib.mkOption {
      type = lib.types.attrsOf lib.types.str;
      default = { };
      description = "Additional environment variables passed to CAP-gate.";
    };
  };

  config = lib.mkIf cfg.enable {
    srv.podman.enable = true;

    virtualisation.oci-containers.containers.cap-gate = {
      image = cfg.image;
      autoStart = true;
      extraOptions = [ "--network=host" ];
      volumes = lib.optional (policyFile != null) "${policyFile}:/etc/cap-gate/policy.json:ro";
      environment = {
        BIND = "127.0.0.1:${toString cfg.port}";
        TARGET = " ";
        CAP_GATE_EVENTS = lib.boolToString cfg.events;
        CAP_MAZE = lib.boolToString cfg.maze;
        CAP_MAZE_DENIED = lib.boolToString cfg.mazeDenied;
      }
      // lib.optionalAttrs (cfg.capEndpoint != null) {
        CAP_ENDPOINT = cfg.capEndpoint;
      }
      // lib.optionalAttrs (policyFile != null) {
        CAP_POLICY = "/etc/cap-gate/policy.json";
      }
      // cfg.extraEnvironment;
      environmentFiles = lib.optional (cfg.environmentFile != null) cfg.environmentFile;
    };

    systemd.services.podman-cap-gate = {
      after = [ "network.target" "podman-cap.service" ];
      wants = [ "podman-cap.service" ];
    };
  };
}
