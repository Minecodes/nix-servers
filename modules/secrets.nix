# SOPS/age secrets integration module (spec 000005, 000007, 000016).
{ config, lib, ... }:

let
  cfg = config.srv.secrets;
in
{
  options.srv.secrets = {
    enable = lib.mkEnableOption "sops-nix YAML secrets integration with host SSH Ed25519 age key";

    defaultSopsFile = lib.mkOption {
      type = lib.types.nullOr lib.types.path;
      default = null;
      description = "Optional default SOPS YAML file path.";
    };

    sshKeyPaths = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [ "/etc/ssh/ssh_host_ed25519_key" ];
      description = "SSH host key paths used by sops-nix to derive the age decryption key.";
    };
  };

  config = lib.mkIf cfg.enable {
    sops = lib.mkMerge [
      {
        defaultSopsFormat = "yaml";
        age.sshKeyPaths = cfg.sshKeyPaths;
      }
      (lib.mkIf (cfg.defaultSopsFile != null) {
        defaultSopsFile = cfg.defaultSopsFile;
      })
    ];
  };
}
