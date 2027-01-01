# Podman OCI container runtime module (spec 000005, 000013, 000015).
{ config, lib, ... }:

let
  cfg = config.srv.podman;
in
{
  options.srv.podman = {
    enable = lib.mkEnableOption "Podman OCI container runtime with default network DNS";

    containers = lib.mkOption {
      type = lib.types.attrsOf (lib.types.submodule {
        options = {
          image = lib.mkOption {
            type = lib.types.str;
            description = "Pinned OCI image reference.";
          };

          hostPort = lib.mkOption {
            type = lib.types.port;
            description = "Loopback host TCP port bound strictly to 127.0.0.1.";
          };

          containerPort = lib.mkOption {
            type = lib.types.port;
            description = "Container TCP port to publish on loopback.";
          };

          environment = lib.mkOption {
            type = lib.types.attrsOf lib.types.str;
            default = { };
            description = "Non-secret environment variables.";
          };

          environmentFiles = lib.mkOption {
            type = lib.types.listOf lib.types.str;
            default = [ ];
            description = "Runtime secret environment file paths (e.g. from sops-nix).";
          };

          volumes = lib.mkOption {
            type = lib.types.listOf lib.types.str;
            default = [ ];
            description = "Container volume mounts.";
          };

          autoStart = lib.mkOption {
            type = lib.types.bool;
            default = true;
            description = "Whether to start the container automatically at boot.";
          };

          extraOptions = lib.mkOption {
            type = lib.types.listOf lib.types.str;
            default = [ ];
            description = "Additional flags passed to podman run.";
          };
        };
      });
      default = { };
      description = "Loopback-bound OCI containers managed via virtualisation.oci-containers.";
    };
  };

  config = lib.mkIf cfg.enable {
    virtualisation = {
      containers.enable = true;
      podman = {
        enable = true;
        defaultNetwork.settings.dns_enabled = true;
      };
      oci-containers = {
        backend = "podman";
        containers = lib.mapAttrs (_name: c: {
          image = c.image;
          autoStart = c.autoStart;
          ports = [ "127.0.0.1:${toString c.hostPort}:${toString c.containerPort}" ];
          environment = c.environment;
          environmentFiles = c.environmentFiles;
          volumes = c.volumes;
          extraOptions =
            lib.optional (c.containerPort < 1024) "--sysctl=net.ipv4.ip_unprivileged_port_start=${toString c.containerPort}"
            ++ c.extraOptions;
        }) cfg.containers;
      };
    };
  };
}
