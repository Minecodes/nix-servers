# WireGuard hub and dual-stack split-tunnel forwarding module (spec 000005, 000008, 000016).
{ config, lib, pkgs, ... }:

let
  cfg = config.srv.wireguard;
in
{
  options.srv.wireguard = {
    enable = lib.mkEnableOption "WireGuard wg0 hub with dual-stack split-tunnel forwarding";

    ips = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [ "10.100.0.1/24" "fd31:bf08:57cb::1/128" ];
      description = "IPv4 and IPv6 addresses assigned to wg0.";
    };

    listenPort = lib.mkOption {
      type = lib.types.port;
      default = 51820;
      description = "UDP listen port for wg0.";
    };

    privateKeyFile = lib.mkOption {
      type = lib.types.str;
      description = "Runtime path to the WireGuard private key file (e.g. from sops-nix).";
    };

    peers = lib.mkOption {
      type = lib.types.listOf (lib.types.attrsOf lib.types.anything);
      default = [ ];
      description = "WireGuard peer definitions passed to networking.wireguard.interfaces.wg0.peers.";
    };

    openFirewall = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Whether to open the WireGuard UDP listen port in the firewall.";
    };
  };

  config = lib.mkIf cfg.enable {
    networking.firewall.allowedUDPPorts = lib.mkIf cfg.openFirewall [ cfg.listenPort ];

    networking.wireguard = {
      enable = true;
      interfaces.wg0 = {
        ips = cfg.ips;
        listenPort = cfg.listenPort;
        privateKeyFile = cfg.privateKeyFile;
        peers = cfg.peers;

        postSetup = ''
          ${pkgs.iptables}/bin/iptables -A FORWARD -i wg0 -o wg0 -j ACCEPT
          ${pkgs.iptables}/bin/ip6tables -A FORWARD -i wg0 -o wg0 -j ACCEPT
        '';
        postShutdown = ''
          ${pkgs.iptables}/bin/iptables -D FORWARD -i wg0 -o wg0 -j ACCEPT
          ${pkgs.iptables}/bin/ip6tables -D FORWARD -i wg0 -o wg0 -j ACCEPT
        '';
      };
    };

    boot.kernel.sysctl = {
      "net.ipv4.ip_forward" = 1;
      "net.ipv6.conf.all.forwarding" = 1;
    };
  };
}
