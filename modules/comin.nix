# Comin GitOps pull-based deployment module (spec 000005, 000015, 000018).
{ config, lib, ... }:

let
  cfg = config.srv.comin;
in
{
  options.srv.comin = {
    enable = lib.mkEnableOption "Comin GitOps pull-based NixOS deployment";

    hostname = lib.mkOption {
      type = lib.types.str;
      default = config.networking.hostName;
      description = "Flake nixosConfigurations attribute name deployed by comin.";
    };

    remoteUrl = lib.mkOption {
      type = lib.types.str;
      description = "Git remote URL polled by comin.";
    };

    branch = lib.mkOption {
      type = lib.types.str;
      default = "main";
      description = "Main Git branch tracked by comin.";
    };

    operation = lib.mkOption {
      type = lib.types.enum [ "switch" "test" "boot" ];
      default = "switch";
      description = "Switch-to-configuration operation executed when the tracked branch updates.";
    };

    pollPeriod = lib.mkOption {
      type = lib.types.int;
      default = 300;
      description = "Git polling interval in seconds.";
    };

    exporterPort = lib.mkOption {
      type = lib.types.port;
      default = 4243;
      description = "Loopback TCP port for the comin Prometheus exporter.";
    };

    sshKeyFile = lib.mkOption {
      type = lib.types.nullOr lib.types.str;
      default = "/etc/ssh/ssh_host_ed25519_key";
      description = "SSH private key path passed via GIT_SSH_COMMAND for private flake inputs.";
    };

    gpgPublicKeyPaths = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [ ];
      description = "Optional armored GPG public key files required to verify commits.";
    };
  };

  config = lib.mkIf cfg.enable {
    services.comin = {
      enable = true;
      hostname = cfg.hostname;
      gpgPublicKeyPaths = cfg.gpgPublicKeyPaths;
      exporter = {
        listen_address = "127.0.0.1";
        port = cfg.exporterPort;
        openFirewall = false;
      };
      remotes = [
        {
          name = "origin";
          url = cfg.remoteUrl;
          branches.main = {
            name = cfg.branch;
            operation = cfg.operation;
          };
          poller.period = cfg.pollPeriod;
        }
      ];
    };

    systemd.services.comin = lib.mkIf (cfg.sshKeyFile != null) {
      environment.GIT_SSH_COMMAND =
        "ssh -i ${cfg.sshKeyFile} -o StrictHostKeyChecking=accept-new";
    };
  };
}
