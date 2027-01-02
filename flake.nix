# Reusable NixOS server modules flake (spec 000001, 000002).
{
  description = "Reusable NixOS server modules under the srv.* namespace";

  inputs = {
    nixpkgs.url = "https://channels.nixos.org/nixpkgs-unstable/nixexprs.tar.zst";
  };

  outputs = { self, nixpkgs }:
    let
      moduleFiles = {
        base = ./modules/base.nix;
        secrets = ./modules/secrets.nix;
        wireguard = ./modules/wireguard.nix;
        caddy = ./modules/caddy.nix;
        cap = ./modules/cap.nix;
        capGate = ./modules/cap-gate.nix;
        stalwart = ./modules/stalwart.nix;
        podman = ./modules/podman.nix;
        apps = ./modules/apps.nix;
        comin = ./modules/comin.nix;
        pocketId = ./modules/pocket-id.nix;
        tinyauth = ./modules/tinyauth.nix;
        ntfy = ./modules/ntfy.nix;
      };
    in
    {
      nixosModules = moduleFiles // {
        default = {
          imports = builtins.attrValues moduleFiles;
        };
      };
    };
}
