# Base firewall, SSH hardening, and admin user module (spec 000005, 000006).
{ config, lib, pkgs, ... }:

let
  cfg = config.srv.base;
in
{
  options.srv.base = {
    enable = lib.mkEnableOption "base server hardening, SSH, locale, and admin user setup";

    adminUser = lib.mkOption {
      type = lib.types.str;
      default = "thies";
      description = "Name of the non-root administrative user.";
    };

    authorizedKeys = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [ ];
      description = "SSH public keys authorized for the administrative user.";
    };

    extraPackages = lib.mkOption {
      type = lib.types.listOf lib.types.package;
      default = [ ];
      description = "Additional system packages to install.";
    };
  };

  config = lib.mkIf cfg.enable {
    nix.settings.experimental-features = [ "nix-command" "flakes" ];

    i18n.defaultLocale = "en_US.UTF-8";
    console = {
      font = "Lat2-Terminus16";
      keyMap = "de";
    };

    networking.firewall.enable = true;

    services.openssh = {
      enable = true;
      openFirewall = true;
      settings = {
        PermitRootLogin = "no";
        PasswordAuthentication = false;
        KbdInteractiveAuthentication = false;
      };
    };

    users.users.${cfg.adminUser} = {
      isNormalUser = true;
      extraGroups = [ "wheel" "networkmanager" ];
      openssh.authorizedKeys.keys = cfg.authorizedKeys;
    };

    security.sudo.wheelNeedsPassword = false;

    environment.systemPackages = (with pkgs; [
      vim
      neovim
      git
      curl
      htop
      tmux
      dnsutils
    ]) ++ cfg.extraPackages;
  };
}
