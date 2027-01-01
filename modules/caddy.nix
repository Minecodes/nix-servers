# Caddy reverse proxy module with (gdpr) and (gate) snippets (spec 000005, 000009, 000016).
{ config, lib, ... }:

let
  cfg = config.srv.caddy;
in
{
  options.srv.caddy = {
    enable = lib.mkEnableOption "Caddy reverse proxy with shared (gdpr) and (gate) snippets";

    capGateAddress = lib.mkOption {
      type = lib.types.str;
      default = "http://127.0.0.1:11115";
      description = "Loopback base URL of the CAP-gate forward-auth service.";
    };

    environmentFile = lib.mkOption {
      type = lib.types.nullOr lib.types.str;
      default = null;
      description = "Optional runtime environment file path (e.g. from sops-nix).";
    };

    accessLogs = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = "Enable per-virtual-host Caddy HTTP access logs on disk.";
    };
  };

  options.services.caddy.virtualHosts = lib.mkOption {
    type = lib.types.attrsOf (lib.types.submodule {
      config.logFormat = lib.mkIf (cfg.enable && !cfg.accessLogs) (lib.mkDefault null);
    });
  };

  config = lib.mkIf cfg.enable {
    networking.firewall.allowedTCPPorts = [ 80 443 ];

    services.caddy = lib.mkMerge [
      {
        enable = true;
        extraConfig = ''
          (gdpr) {
            reverse_proxy {args[0]} {
              header_up -X-Forwarded-For
              header_up -X-Real-IP
              header_up -Forwarded
              header_up -User-Agent
              header_up -Referer
              header_up -True-Client-IP
              header_up -Accept-Language
            }
          }

          (gate) {
            handle /.cap/* {
              reverse_proxy ${cfg.capGateAddress}
            }

            handle {
              forward_auth ${cfg.capGateAddress} {
                uri /.cap/check
                trusted_proxies private_ranges
                header_up X-Real-IP {remote_host}
                header_up X-Forwarded-Method {method}
                @unauthorized status 401
                handle_response @unauthorized {
                  redir * /.cap/?redir={uri} 307
                }
              }

              reverse_proxy {args[0]} {
                header_up -X-Forwarded-For
                header_up -X-Real-IP
                header_up -Forwarded
                header_up -User-Agent
                header_up -Referer
                header_up -True-Client-IP
                header_up -Accept-Language
              }
            }
          }
        '';
      }
      (lib.mkIf (cfg.environmentFile != null) {
        environmentFile = cfg.environmentFile;
      })
    ];
  };
}
