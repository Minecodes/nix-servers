# Caddy reverse proxy module with (gdpr), (gate), and declarative routes (spec 000005, 000009, 000016, 000020).
{ config, lib, ... }:

let
  cfg = config.srv.caddy;

  gdprHeaderLines = [
    "header_up -X-Forwarded-For"
    "header_up -X-Real-IP"
    "header_up -Forwarded"
    "header_up -User-Agent"
    "header_up -Referer"
    "header_up -True-Client-IP"
    "header_up -Accept-Language"
  ];

  formatPeerIp = ipCidr:
    let
      ip = builtins.head (lib.splitString "/" ipCidr);
    in
    if lib.hasInfix ":" ip then "[${ip}]" else ip;

  extractPeerIp = peer:
    let
      ips = peer.allowedIPs or [ ];
      v4 = builtins.filter (ip: !(lib.hasInfix ":" ip)) ips;
    in
    if v4 != [ ] then formatPeerIp (builtins.head v4)
    else if ips != [ ] then formatPeerIp (builtins.head ips)
    else null;

  wireguardPeers = config.srv.wireguard.peers or [ ];
  wireguardPeerIps = lib.listToAttrs (
    builtins.concatMap (peer:
      let
        ip = extractPeerIp peer;
      in
      if (peer ? name) && peer.name != "" && ip != null then
        [ (lib.nameValuePair peer.name ip) ]
      else
        [ ]
    ) wireguardPeers
  );
  resolvedPeers = wireguardPeerIps // cfg.peers;

  extractHost = url:
    let
      withoutScheme = lib.removePrefix "https://" (lib.removePrefix "http://" url);
      authority = builtins.head (lib.splitString "/" withoutScheme);
      hostPart = builtins.head (lib.splitString ":" authority);
    in
    lib.toLower (lib.removeSuffix "." hostPart);

  cookieDomainOf = host:
    let
      parts = lib.splitString "." (lib.toLower (lib.removeSuffix "." host));
    in
    if builtins.length parts > 2 then
      lib.concatStringsSep "." (builtins.tail parts)
    else
      lib.toLower (lib.removeSuffix "." host);

  matchesCookieDomain = cookieDomain: domain:
    let
      d = lib.toLower (lib.removeSuffix "." domain);
      cd = lib.toLower (lib.removeSuffix "." cookieDomain);
    in
    d == cd || lib.hasSuffix ".${cd}" d;

  enabledTinyauthInstances = lib.filterAttrs (_: inst: inst.enable) (config.srv.tinyauth.instances or { });

  matchingTinyauthNames = domain:
    builtins.attrNames (
      lib.filterAttrs (
        _: inst: matchesCookieDomain (cookieDomainOf (extractHost inst.appUrl)) domain
      ) enabledTinyauthInstances
    );

  resolveTinyauthInstance = domain: route:
    if route.tinyauthInstance != null then
      enabledTinyauthInstances.${route.tinyauthInstance} or null
    else
      let
        matches = matchingTinyauthNames domain;
      in
      if builtins.length matches == 1 then
        enabledTinyauthInstances.${builtins.head matches}
      else
        null;

  resolveTarget = route:
    if route.upstream != null then
      route.upstream
    else if route.peer != null && route.port != null && (resolvedPeers ? ${route.peer}) then
      "${route.scheme}://${resolvedPeers.${route.peer}}:${toString route.port}"
    else
      "http://invalid.invalid";

  indent = n: lines:
    let
      pad = lib.concatStrings (builtins.genList (_: " ") n);
    in
    lib.concatMapStringsSep "\n" (line: if line == "" then "" else "${pad}${line}") lines;

  transportBlock = route:
    let
      opts =
        lib.optional (route.dialTimeout != null && route.dialTimeout != "") "dial_timeout ${route.dialTimeout}"
        ++ lib.optional route.insecureTls "tls_insecure_skip_verify";
    in
    if opts == [ ] then
      [ ]
    else
      [ "transport http {" ]
      ++ map (l: "  ${l}") opts
      ++ [ "}" ];

  reverseProxyLines = target: extraLines:
    if extraLines == [ ] then
      [ "reverse_proxy ${target}" ]
    else
      [ "reverse_proxy ${target} {" ]
      ++ map (l: "  ${l}") extraLines
      ++ [ "}" ];

  renderRouteConfig = domain: route:
    let
      target = resolveTarget route;
      transport = transportBlock route;
      tinyauthInst = resolveTinyauthInstance domain route;
      tinyauthUrl =
        if tinyauthInst != null then
          "http://127.0.0.1:${toString tinyauthInst.port}"
        else
          "http://127.0.0.1:0";

      modeLines =
        if route.mode == "direct" then
          reverseProxyLines target transport
        else if route.mode == "gdpr" then
          reverseProxyLines target (gdprHeaderLines ++ transport)
        else if route.mode == "gate" then
          [
            "handle /.cap/* {"
            "  reverse_proxy ${cfg.capGateAddress}"
            "}"
            ""
            "handle {"
            "  forward_auth ${cfg.capGateAddress} {"
            "    uri /.cap/check"
            "    trusted_proxies private_ranges"
            "    header_up X-Real-IP {remote_host}"
            "    header_up X-Forwarded-Method {method}"
            "    @unauthorized status 401"
            "    handle_response @unauthorized {"
            "      redir * /.cap/?redir={uri} 307"
            "    }"
            "  }"
            ""
          ]
          ++ map (l: "  ${l}") (reverseProxyLines target (gdprHeaderLines ++ transport))
          ++ [ "}" ]
        else
          [
            "route {"
            "  request_header -Remote-User"
            "  request_header -Remote-Groups"
            "  request_header -Remote-Name"
            "  request_header -Remote-Email"
            ""
            "  forward_auth ${tinyauthUrl} {"
            "    uri /api/auth/caddy"
            "    copy_headers Remote-User Remote-Groups Remote-Name Remote-Email"
            "  }"
            ""
          ]
          ++ map (l: "  ${l}") (reverseProxyLines target transport)
          ++ [ "}" ];

      extra = lib.optionalString (route.extraConfig != "") "\n${lib.removeSuffix "\n" route.extraConfig}";
    in
    "${indent 0 modeLines}${extra}\n";

  routeModule = lib.types.submodule {
    options = {
      peer = lib.mkOption {
        type = lib.types.nullOr lib.types.str;
        default = null;
        description = "WireGuard peer name resolved from srv.wireguard.peers or srv.caddy.peers.";
      };

      port = lib.mkOption {
        type = lib.types.nullOr lib.types.port;
        default = null;
        description = "Backend TCP port on the WireGuard peer.";
      };

      scheme = lib.mkOption {
        type = lib.types.enum [ "http" "https" ];
        default = "http";
        description = "Upstream URL scheme when using peer and port.";
      };

      upstream = lib.mkOption {
        type = lib.types.nullOr lib.types.str;
        default = null;
        description = "Direct upstream URL (mutually exclusive with peer and port).";
      };

      mode = lib.mkOption {
        type = lib.types.enum [ "direct" "gdpr" "gate" "tinyauth" ];
        default = "direct";
        description = "Reverse-proxy policy mode for this virtual host.";
      };

      insecureTls = lib.mkOption {
        type = lib.types.bool;
        default = false;
        description = "Skip TLS certificate verification on HTTPS upstreams.";
      };

      dialTimeout = lib.mkOption {
        type = lib.types.nullOr lib.types.str;
        default = "5s";
        description = "HTTP transport dial_timeout so offline WireGuard peers fail fast.";
      };

      tinyauthInstance = lib.mkOption {
        type = lib.types.nullOr lib.types.str;
        default = null;
        description = "Explicit srv.tinyauth.instances name for tinyauth mode.";
      };

      groups = lib.mkOption {
        type = lib.types.listOf lib.types.str;
        default = [ ];
        description = "Allowed OIDC groups for tinyauth mode (OR semantics).";
      };

      ipBypass = lib.mkOption {
        type = lib.types.listOf lib.types.str;
        default = [ ];
        description = "IP addresses or CIDR ranges that bypass Tinyauth authentication.";
      };

      pathAllow = lib.mkOption {
        type = lib.types.nullOr lib.types.str;
        default = null;
        description = "Regex matching paths that bypass Tinyauth authentication.";
      };

      extraConfig = lib.mkOption {
        type = lib.types.lines;
        default = "";
        description = "Additional Caddyfile directives appended to the virtual host.";
      };
    };
  };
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

    peers = lib.mkOption {
      type = lib.types.attrsOf lib.types.str;
      default = { };
      description = "Optional peer name to IP address overrides merged over srv.wireguard.peers.";
    };

    routes = lib.mkOption {
      type = lib.types.attrsOf routeModule;
      default = { };
      description = "Declarative Caddy reverse-proxy routes supporting WireGuard peers, direct upstreams, GDPR/CAP-gate modes, and Tinyauth forward_auth.";
    };
  };

  options.services.caddy.virtualHosts = lib.mkOption {
    type = lib.types.attrsOf (lib.types.submodule {
      config.logFormat = lib.mkIf (cfg.enable && !cfg.accessLogs) (lib.mkDefault null);
    });
  };

  config = lib.mkIf cfg.enable {
    assertions = lib.concatMap (domain:
      let
        route = cfg.routes.${domain};
        hasPeerTarget = route.peer != null && route.port != null;
        hasPartialPeer = (route.peer != null) != (route.port != null);
        hasUpstream = route.upstream != null;
        tinyauthMatches = matchingTinyauthNames domain;
        explicitInst =
          if route.tinyauthInstance != null then
            enabledTinyauthInstances.${route.tinyauthInstance} or null
          else
            null;
        explicitDomainOk =
          explicitInst != null
          && matchesCookieDomain (cookieDomainOf (extractHost explicitInst.appUrl)) domain;
        hasTinyauthOnlyOpts =
          route.groups != [ ]
          || route.ipBypass != [ ]
          || route.pathAllow != null
          || route.tinyauthInstance != null;
      in
      [
        {
          assertion = !hasPartialPeer;
          message = "srv.caddy.routes.'${domain}' must specify both 'peer' and 'port' together.";
        }
        {
          assertion = hasPeerTarget != hasUpstream;
          message = "srv.caddy.routes.'${domain}' must set either ('peer' and 'port') or 'upstream', not both or neither.";
        }
        {
          assertion = route.peer == null || (resolvedPeers ? ${route.peer});
          message = "srv.caddy.routes.'${domain}' references unknown WireGuard peer '${toString route.peer}'.";
        }
        {
          assertion = route.mode != "tinyauth" || (
            if route.tinyauthInstance != null then
              explicitInst != null && explicitDomainOk
            else
              builtins.length tinyauthMatches == 1
          );
          message =
            if route.tinyauthInstance != null then
              if explicitInst == null then
                "srv.caddy.routes.'${domain}' references missing or disabled Tinyauth instance '${route.tinyauthInstance}'."
              else
                "srv.caddy.routes.'${domain}' specifies Tinyauth instance '${route.tinyauthInstance}', whose cookie domain does not match '${domain}'."
            else
              "srv.caddy.routes.'${domain}' requires exactly one enabled Tinyauth instance matching its root domain (found ${toString (builtins.length tinyauthMatches)}).";
        }
        {
          assertion = route.mode == "tinyauth" || !hasTinyauthOnlyOpts;
          message = "srv.caddy.routes.'${domain}' sets Tinyauth options (groups/ipBypass/pathAllow/tinyauthInstance) while mode is '${route.mode}'.";
        }
      ]
    ) (builtins.attrNames cfg.routes);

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
        virtualHosts = lib.mapAttrs (domain: route: {
          extraConfig = renderRouteConfig domain route;
        }) cfg.routes;
      }
      (lib.mkIf (cfg.environmentFile != null) {
        environmentFile = cfg.environmentFile;
      })
    ];
  };
}
