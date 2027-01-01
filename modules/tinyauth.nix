# Multi-instance Tinyauth forward-auth module (spec 000005, 000015, 000016, 000020).
{ config, lib, pkgs, ... }:

let
  cfg = config.srv.tinyauth;
  format = pkgs.formats.keyValue { };

  stripScheme = url:
    lib.removePrefix "https://" (lib.removePrefix "http://" url);

  extractHost = url:
    let
      withoutScheme = stripScheme url;
      authority = builtins.head (lib.splitString "/" withoutScheme);
      hostPart = builtins.head (lib.splitString ":" authority);
    in
    lib.toLower (lib.removeSuffix "." hostPart);

  hasValidScheme = url:
    lib.hasPrefix "https://" url || lib.hasPrefix "http://" url;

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

  sanitizeKey = str:
    let
      chars = lib.stringToCharacters (lib.toUpper str);
      isAlphaNum = c: builtins.match "[A-Z0-9]" c != null;
    in
    lib.concatStrings (builtins.filter isAlphaNum chars);

  enabledInstances = lib.filterAttrs (_: inst: inst.enable) cfg.instances;
  enabledNames = builtins.attrNames enabledInstances;

  findDuplicateValues = pairs:
    let
      grouped = builtins.groupBy (p: toString p.value) pairs;
    in
    lib.filterAttrs (_: items: builtins.length items > 1) grouped;

  duplicatePorts = findDuplicateValues (
    map (name: {
      inherit name;
      value = enabledInstances.${name}.port;
    }) enabledNames
  );

  duplicateDomains = findDuplicateValues (
    map (name: {
      inherit name;
      value = cookieDomainOf (extractHost enabledInstances.${name}.appUrl);
    }) enabledNames
  );

  caddyEnabled = config.srv.caddy.enable or false;
  caddyRoutes = config.srv.caddy.routes or { };

  routeAppEntriesFor = instName: inst:
    let
      instCookieDomain = cookieDomainOf (extractHost inst.appUrl);
      matchedRoutes = lib.filterAttrs (
        domain: route:
          route.mode == "tinyauth"
          && (
            route.tinyauthInstance == instName
            || (route.tinyauthInstance == null && matchesCookieDomain instCookieDomain domain)
          )
      ) caddyRoutes;
    in
    lib.mapAttrs (domain: route: {
      inherit domain;
      groups = route.groups;
      usersAllow = [ ];
      usersBlock = [ ];
      ipAllow = [ ];
      ipBlock = [ ];
      ipBypass = route.ipBypass;
      pathAllow = route.pathAllow;
      pathBlock = null;
    }) matchedRoutes;

  mergedAppsFor = instName: inst:
    (routeAppEntriesFor instName inst) // inst.apps;

  duplicateAppKeysFor = instName: inst:
    findDuplicateValues (
      map (appName: {
        name = appName;
        value = sanitizeKey appName;
      }) (builtins.attrNames (mergedAppsFor instName inst))
    );

  mkSettingsAttrs = instName: inst:
    let
      base = {
        APPURL = inst.appUrl;
        SERVER_ADDRESS = "127.0.0.1";
        SERVER_PORT = inst.port;
        ANALYTICS_ENABLED = false;
        LABELPROVIDER = "none";
        AUTH_SECURECOOKIE = inst.secureCookie;
        AUTH_TRUSTEDPROXIES = lib.concatStringsSep "," inst.trustedProxies;
        DATABASE_PATH = "${inst.dataDir}/tinyauth.db";
        RESOURCES_PATH = "${inst.dataDir}/resources";
      } // lib.optionalAttrs (inst.autoRedirect != null && inst.autoRedirect != "") {
        OAUTH_AUTOREDIRECT = inst.autoRedirect;
      };

      providerAttrs = lib.foldl' (acc: provName:
        let
          prov = inst.providers.${provName};
          pKey = sanitizeKey provName;
          issuer = if prov.issuerUrl != null then lib.removeSuffix "/" prov.issuerUrl else null;
          authUrl =
            if prov.authUrl != null then prov.authUrl
            else if issuer != null then "${issuer}/authorize"
            else null;
          tokenUrl =
            if prov.tokenUrl != null then prov.tokenUrl
            else if issuer != null then "${issuer}/api/oidc/token"
            else null;
          userinfoUrl =
            if prov.userinfoUrl != null then prov.userinfoUrl
            else if issuer != null then "${issuer}/api/oidc/userinfo"
            else null;
          redirectUrl =
            if prov.redirectUrl != null then prov.redirectUrl
            else "${lib.removeSuffix "/" inst.appUrl}/api/oauth/callback/${provName}";
        in
        acc
        // lib.optionalAttrs (prov.name != null) { "OAUTH_PROVIDERS_${pKey}_NAME" = prov.name; }
        // lib.optionalAttrs (prov.clientId != null) { "OAUTH_PROVIDERS_${pKey}_CLIENTID" = prov.clientId; }
        // lib.optionalAttrs (prov.clientSecretFile != null) { "OAUTH_PROVIDERS_${pKey}_CLIENTSECRETFILE" = toString prov.clientSecretFile; }
        // lib.optionalAttrs (authUrl != null) { "OAUTH_PROVIDERS_${pKey}_AUTHURL" = authUrl; }
        // lib.optionalAttrs (tokenUrl != null) { "OAUTH_PROVIDERS_${pKey}_TOKENURL" = tokenUrl; }
        // lib.optionalAttrs (userinfoUrl != null) { "OAUTH_PROVIDERS_${pKey}_USERINFOURL" = userinfoUrl; }
        // { "OAUTH_PROVIDERS_${pKey}_REDIRECTURL" = redirectUrl; }
        // lib.optionalAttrs (prov.scopes != [ ]) { "OAUTH_PROVIDERS_${pKey}_SCOPES" = lib.concatStringsSep "," prov.scopes; }
        // lib.optionalAttrs (prov.groupsClaim != null) { "OAUTH_PROVIDERS_${pKey}_CLAIMS_GROUPS" = prov.groupsClaim; }
        // lib.optionalAttrs (prov.whitelist != [ ]) { "OAUTH_PROVIDERS_${pKey}_WHITELIST" = lib.concatStringsSep "," prov.whitelist; }
      ) { } (builtins.attrNames inst.providers);

      mergedApps = mergedAppsFor instName inst;
      appAttrs = lib.foldl' (acc: appName:
        let
          app = mergedApps.${appName};
          aKey = sanitizeKey appName;
        in
        acc
        // { "APPS_${aKey}_CONFIG_DOMAIN" = app.domain; }
        // lib.optionalAttrs (app.groups != [ ]) { "APPS_${aKey}_OAUTH_GROUPS" = lib.concatStringsSep "," app.groups; }
        // lib.optionalAttrs (app.usersAllow != [ ]) { "APPS_${aKey}_USERS_ALLOW" = lib.concatStringsSep "," app.usersAllow; }
        // lib.optionalAttrs (app.usersBlock != [ ]) { "APPS_${aKey}_USERS_BLOCK" = lib.concatStringsSep "," app.usersBlock; }
        // lib.optionalAttrs (app.ipAllow != [ ]) { "APPS_${aKey}_IP_ALLOW" = lib.concatStringsSep "," app.ipAllow; }
        // lib.optionalAttrs (app.ipBlock != [ ]) { "APPS_${aKey}_IP_BLOCK" = lib.concatStringsSep "," app.ipBlock; }
        // lib.optionalAttrs (app.ipBypass != [ ]) { "APPS_${aKey}_IP_BYPASS" = lib.concatStringsSep "," app.ipBypass; }
        // lib.optionalAttrs (app.pathAllow != null) { "APPS_${aKey}_PATH_ALLOW" = app.pathAllow; }
        // lib.optionalAttrs (app.pathBlock != null) { "APPS_${aKey}_PATH_BLOCK" = app.pathBlock; }
      ) { } (builtins.attrNames mergedApps);
    in
    lib.mapAttrs' (k: v: lib.nameValuePair "TINYAUTH_${k}" v) (
      base // providerAttrs // appAttrs // inst.extraSettings
    );

  mkSettingsFile = instName: inst:
    format.generate "tinyauth-${instName}-env-vars" (mkSettingsAttrs instName inst);

  providerModule = lib.types.submodule {
    options = {
      name = lib.mkOption {
        type = lib.types.nullOr lib.types.str;
        default = null;
        description = "Optional display name for the OIDC provider in the Tinyauth UI.";
      };

      clientId = lib.mkOption {
        type = lib.types.nullOr lib.types.str;
        default = null;
        description = "Optional OIDC client ID (may also be supplied via environmentFile).";
      };

      clientSecretFile = lib.mkOption {
        type = lib.types.nullOr lib.types.path;
        default = null;
        description = "Optional path to a file containing the OIDC client secret.";
      };

      issuerUrl = lib.mkOption {
        type = lib.types.nullOr lib.types.str;
        default = null;
        description = "Optional Pocket ID issuer base URL used to derive default auth, token, and userinfo URLs.";
      };

      authUrl = lib.mkOption {
        type = lib.types.nullOr lib.types.str;
        default = null;
        description = "OAuth authorization endpoint URL.";
      };

      tokenUrl = lib.mkOption {
        type = lib.types.nullOr lib.types.str;
        default = null;
        description = "OAuth token endpoint URL.";
      };

      userinfoUrl = lib.mkOption {
        type = lib.types.nullOr lib.types.str;
        default = null;
        description = "OAuth userinfo endpoint URL.";
      };

      redirectUrl = lib.mkOption {
        type = lib.types.nullOr lib.types.str;
        default = null;
        description = "OAuth callback URL; defaults to <appUrl>/api/oauth/callback/<provider>.";
      };

      scopes = lib.mkOption {
        type = lib.types.listOf lib.types.str;
        default = [ "openid" "profile" "email" "groups" ];
        description = "OIDC scopes requested from the provider.";
      };

      groupsClaim = lib.mkOption {
        type = lib.types.nullOr lib.types.str;
        default = null;
        description = "Optional custom claim name containing user groups.";
      };

      whitelist = lib.mkOption {
        type = lib.types.listOf lib.types.str;
        default = [ ];
        description = "Optional email or domain whitelist for this provider.";
      };
    };
  };

  appModule = lib.types.submodule {
    options = {
      domain = lib.mkOption {
        type = lib.types.str;
        description = "Exact domain matched against X-Forwarded-Host.";
      };

      groups = lib.mkOption {
        type = lib.types.listOf lib.types.str;
        default = [ ];
        description = "OIDC groups allowed to access this app (OR semantics).";
      };

      usersAllow = lib.mkOption {
        type = lib.types.listOf lib.types.str;
        default = [ ];
        description = "Local usernames allowed to access this app.";
      };

      usersBlock = lib.mkOption {
        type = lib.types.listOf lib.types.str;
        default = [ ];
        description = "Local usernames blocked from accessing this app.";
      };

      ipAllow = lib.mkOption {
        type = lib.types.listOf lib.types.str;
        default = [ ];
        description = "IP addresses or CIDR ranges allowed to access this app.";
      };

      ipBlock = lib.mkOption {
        type = lib.types.listOf lib.types.str;
        default = [ ];
        description = "IP addresses or CIDR ranges blocked from accessing this app.";
      };

      ipBypass = lib.mkOption {
        type = lib.types.listOf lib.types.str;
        default = [ ];
        description = "IP addresses or CIDR ranges that bypass authentication for this app.";
      };

      pathAllow = lib.mkOption {
        type = lib.types.nullOr lib.types.str;
        default = null;
        description = "Regex matching paths where authentication is disabled.";
      };

      pathBlock = lib.mkOption {
        type = lib.types.nullOr lib.types.str;
        default = null;
        description = "Regex matching paths where authentication is enforced.";
      };
    };
  };

  instanceModule = lib.types.submodule ({ name, config, ... }: {
    options = {
      enable = lib.mkOption {
        type = lib.types.bool;
        default = true;
        description = "Enable this Tinyauth instance.";
      };

      appUrl = lib.mkOption {
        type = lib.types.str;
        description = "Public HTTPS base URL of this Tinyauth instance (e.g. https://auth.mcds.moe).";
      };

      port = lib.mkOption {
        type = lib.types.port;
        description = "Unique loopback TCP port on 127.0.0.1 for this Tinyauth instance.";
      };

      environmentFile = lib.mkOption {
        type = lib.types.path;
        description = "Runtime environment file supplying secrets such as OIDC client secrets (e.g. from sops-nix).";
      };

      dataDir = lib.mkOption {
        type = lib.types.path;
        default = "/var/lib/tinyauth/${name}";
        description = "Directory holding the SQLite database and resources for this instance.";
      };

      manageCaddyHost = lib.mkOption {
        type = lib.types.bool;
        default = true;
        description = "Auto-register the appUrl hostname in Caddy when srv.caddy.enable is true.";
      };

      trustedProxies = lib.mkOption {
        type = lib.types.listOf lib.types.str;
        default = [ "127.0.0.1/32" "::1/128" ];
        description = "Trusted proxy CIDR list for X-Forwarded-For handling.";
      };

      secureCookie = lib.mkOption {
        type = lib.types.bool;
        default = true;
        description = "Mark session cookies as Secure (HTTPS only).";
      };

      autoRedirect = lib.mkOption {
        type = lib.types.nullOr lib.types.str;
        description = "OIDC provider ID for automatic login redirection; defaults to \"pocketid\" when configured.";
      };

      providers = lib.mkOption {
        type = lib.types.attrsOf providerModule;
        default = { };
        description = "OIDC/OAuth provider definitions for this Tinyauth instance.";
      };

      apps = lib.mkOption {
        type = lib.types.attrsOf appModule;
        default = { };
        description = "Explicit per-app access rules merged with matching srv.caddy.routes entries.";
      };

      extraSettings = lib.mkOption {
        type = lib.types.attrsOf (lib.types.oneOf [ lib.types.str lib.types.int lib.types.bool ]);
        default = { };
        description = "Additional TINYAUTH_* environment variables (without the TINYAUTH_ prefix).";
      };
    };

    config.autoRedirect = lib.mkDefault (
      if config.providers ? pocketid then "pocketid" else null
    );
  });
in
{
  options.srv.tinyauth = {
    package = lib.mkPackageOption pkgs "tinyauth" { };

    user = lib.mkOption {
      type = lib.types.str;
      default = "tinyauth";
      description = "System user under which Tinyauth instances run.";
    };

    group = lib.mkOption {
      type = lib.types.str;
      default = "tinyauth";
      description = "System group under which Tinyauth instances run.";
    };

    instances = lib.mkOption {
      type = lib.types.attrsOf instanceModule;
      default = { };
      description = "Per-root-domain Tinyauth forward-auth instances.";
    };
  };

  config = lib.mkIf (enabledInstances != { }) {
    assertions =
      [
        {
          assertion = duplicatePorts == { };
          message = "srv.tinyauth.instances must use unique TCP ports. Duplicates: ${
            lib.concatStringsSep ", " (
              lib.mapAttrsToList (
                port: items: "${port} (${lib.concatStringsSep ", " (map (i: i.name) items)})"
              ) duplicatePorts
            )
          }";
        }
        {
          assertion = duplicateDomains == { };
          message = "srv.tinyauth.instances must use unique cookie root domains. Duplicates: ${
            lib.concatStringsSep ", " (
              lib.mapAttrsToList (
                domain: items: "${domain} (${lib.concatStringsSep ", " (map (i: i.name) items)})"
              ) duplicateDomains
            )
          }";
        }
      ]
      ++ lib.concatMap (instName:
        let
          inst = enabledInstances.${instName};
          host = extractHost inst.appUrl;
          dupApps = duplicateAppKeysFor instName inst;
        in
        [
          {
            assertion = hasValidScheme inst.appUrl && host != "" && lib.hasInfix "." host;
            message = "srv.tinyauth.instances.${instName}.appUrl must start with http:// or https:// and contain a valid domain name (got ${inst.appUrl}).";
          }
          {
            assertion = dupApps == { };
            message = "srv.tinyauth.instances.${instName} has colliding sanitized app keys: ${
              lib.concatStringsSep ", " (
                lib.mapAttrsToList (
                  key: items: "${key} (${lib.concatStringsSep ", " (map (i: i.name) items)})"
                ) dupApps
              )
            }";
          }
          {
            assertion = !(caddyEnabled && inst.manageCaddyHost && (caddyRoutes ? ${host}));
            message = "srv.tinyauth.instances.${instName}.appUrl host '${host}' collides with srv.caddy.routes.'${host}'. Set manageCaddyHost = false or remove the duplicate route.";
          }
        ]
      ) enabledNames;

    systemd.tmpfiles.settings = lib.mapAttrs' (instName: inst:
      lib.nameValuePair "tinyauth-${instName}" {
        "/var/lib/tinyauth".d = {
          mode = "0750";
          user = cfg.user;
          group = cfg.group;
        };
        "${inst.dataDir}".d = {
          mode = "0750";
          user = cfg.user;
          group = cfg.group;
        };
      }
    ) enabledInstances;

    systemd.services = lib.mapAttrs' (instName: inst:
      let
        settingsFile = mkSettingsFile instName inst;
      in
      lib.nameValuePair "tinyauth-${instName}" {
        description = "Tinyauth forward-auth (${instName})";
        after = [ "network-online.target" ];
        wants = [ "network-online.target" ];
        wantedBy = [ "multi-user.target" ];
        restartTriggers = [
          cfg.package
          settingsFile
        ];

        environment = {
          GIN_MODE = "release";
          NO_COLOR = "1";
        };

        serviceConfig = {
          Type = "simple";
          User = cfg.user;
          Group = cfg.group;
          WorkingDirectory = inst.dataDir;
          ExecStart = lib.getExe cfg.package;
          Restart = "always";
          RestartSec = "2s";

          # Load declarative settings first so runtime secrets in environmentFile override them (spec 000016, 000020).
          EnvironmentFile = [
            settingsFile
            inst.environmentFile
          ];

          # Hardening aligned with nixpkgs services.tinyauth (spec 000020).
          AmbientCapabilities = "";
          CapabilityBoundingSet = "";
          LockPersonality = true;
          MemoryDenyWriteExecute = true;
          NoNewPrivileges = true;
          PrivateDevices = true;
          PrivateTmp = "disconnected";
          PrivateUsers = true;
          ProcSubset = "pid";
          ProtectClock = true;
          ProtectControlGroups = true;
          ProtectHome = true;
          ProtectHostname = true;
          ProtectKernelLogs = true;
          ProtectKernelModules = true;
          ProtectKernelTunables = true;
          ProtectProc = "invisible";
          ProtectSystem = "strict";
          ReadWritePaths = [ inst.dataDir ];
          RemoveIPC = true;
          RestrictAddressFamilies = [
            "AF_UNIX"
            "AF_INET"
            "AF_INET6"
          ];
          RestrictNamespaces = true;
          RestrictRealtime = true;
          RestrictSUIDSGID = true;
          SystemCallArchitectures = "native";
          SystemCallFilter = [
            "@system-service"
            "~@privileged"
            "~@resources"
          ];
          UMask = "0077";
        };
      }
    ) enabledInstances;

    users.users = lib.optionalAttrs (cfg.user == "tinyauth") {
      tinyauth = {
        isSystemUser = true;
        group = cfg.group;
        description = "Tinyauth user";
        home = "/var/lib/tinyauth";
      };
    };

    users.groups = lib.optionalAttrs (cfg.group == "tinyauth") {
      tinyauth = { };
    };

    # Auto-register each auth portal host in Caddy while keeping X-Forwarded-For (spec 000020).
    services.caddy.virtualHosts = lib.mkIf caddyEnabled (
      lib.mapAttrs' (
        _: inst:
          lib.nameValuePair (extractHost inst.appUrl) {
            extraConfig = ''
              reverse_proxy http://127.0.0.1:${toString inst.port}
            '';
          }
      ) (lib.filterAttrs (_: inst: inst.manageCaddyHost) enabledInstances)
    );
  };
}
