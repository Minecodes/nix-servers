# Declarative ntfy push notification service module (spec 000005, 000015, 000016, 000021).
{ config, lib, pkgs, ... }:

let
  cfg = config.srv.ntfy;
in
{
  options.srv.ntfy = {
    enable = lib.mkEnableOption "declarative ntfy push notification server";

    package = lib.mkOption {
      type = lib.types.package;
      default = pkgs.ntfy-sh;
      defaultText = lib.literalExpression "pkgs.ntfy-sh";
      description = "ntfy-sh package to run with services.ntfy-sh.";
    };

    baseUrl = lib.mkOption {
      type = lib.types.str;
      description = "Public HTTPS base URL where ntfy is served (base-url).";
    };

    port = lib.mkOption {
      type = lib.types.port;
      default = 2586;
      description = "Loopback TCP port for ntfy behind Caddy.";
    };

    behindProxy = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Whether ntfy trusts reverse-proxy headers such as X-Forwarded-For.";
    };

    authDefaultAccess = lib.mkOption {
      type = lib.types.enum [ "deny-all" "read-only" "write-only" "read-write" ];
      default = "deny-all";
      description = "Fallback access policy for unmatched users and topics (auth-default-access).";
    };

    authAccess = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [ ];
      description = "Declarative ACL entries in the form <username>:<topic-pattern>:<access>.";
    };

    enableLogin = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Allow users to sign in via the ntfy web app.";
    };

    requireLogin = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = "Require login for all actions in the ntfy web app.";
    };

    enableSignup = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = "Allow self-service user registration via the web app or API.";
    };

    upstreamBaseUrl = lib.mkOption {
      type = lib.types.nullOr lib.types.str;
      default = null;
      description = "Optional upstream ntfy server URL (e.g. https://ntfy.sh) for iOS instant push delivery.";
    };

    stateDir = lib.mkOption {
      type = lib.types.path;
      default = "/var/lib/ntfy-sh";
      description = "Directory for ntfy SQLite databases and attachment storage.";
    };

    enableCache = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Persist cached messages on disk in SQLite.";
    };

    enableAttachments = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Enable file attachment storage under stateDir.";
    };

    enableWebPush = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = "Enable browser Web Push support with SQLite subscription storage.";
    };

    webPushEmailAddress = lib.mkOption {
      type = lib.types.nullOr lib.types.str;
      default = null;
      description = "Optional contact email address for VAPID Web Push (or pass NTFY_WEB_PUSH_EMAIL_ADDRESS via environmentFile).";
    };

    environmentFile = lib.mkOption {
      type = lib.types.nullOr lib.types.path;
      default = null;
      description = "Optional runtime environment file (e.g. from sops-nix) supplying NTFY_AUTH_USERS, NTFY_AUTH_TOKENS, and VAPID secrets.";
    };

    extraSettings = lib.mkOption {
      type = lib.types.attrsOf lib.types.anything;
      default = { };
      description = "Additional settings merged into services.ntfy-sh.settings.";
    };
  };

  config = lib.mkIf cfg.enable {
    services.ntfy-sh = {
      enable = true;
      package = cfg.package;
      settings = lib.mkMerge [
        {
          base-url = cfg.baseUrl;
          listen-http = "127.0.0.1:${toString cfg.port}";
          behind-proxy = cfg.behindProxy;
          auth-file = "${cfg.stateDir}/user.db";
          auth-default-access = cfg.authDefaultAccess;
          enable-login = cfg.enableLogin;
          require-login = cfg.requireLogin;
          enable-signup = cfg.enableSignup;
        }
        (lib.mkIf (cfg.authAccess != [ ]) {
          auth-access = cfg.authAccess;
        })
        (lib.mkIf cfg.enableCache {
          cache-file = "${cfg.stateDir}/cache.db";
        })
        (lib.mkIf cfg.enableAttachments {
          attachment-cache-dir = "${cfg.stateDir}/attachments";
        })
        (lib.mkIf (cfg.upstreamBaseUrl != null) {
          upstream-base-url = cfg.upstreamBaseUrl;
        })
        (lib.mkIf cfg.enableWebPush {
          web-push-file = "${cfg.stateDir}/webpush.db";
        })
        (lib.mkIf (cfg.webPushEmailAddress != null) {
          web-push-email-address = cfg.webPushEmailAddress;
        })
        cfg.extraSettings
      ];
    };

    systemd.services.ntfy-sh.serviceConfig.EnvironmentFile =
      lib.mkIf (cfg.environmentFile != null) [ cfg.environmentFile ];
  };
}
