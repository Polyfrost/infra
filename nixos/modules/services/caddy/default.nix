{ config, lib, ... }:
let
    cfg = config.custom.services.caddy;
in
{
    options.custom.services.caddy.caddyfile = lib.mkOption {
        description = "The Caddyfile for the reverse proxy container, which is only created when this is set";
        default = null;
        type = lib.types.nullOr lib.types.path;
    };

    config = lib.mkIf (cfg.caddyfile != null) {
        custom.nixos-containers.containers.caddy = {
            config = ./container.nix;

            specialArgs = { inherit (cfg) caddyfile; };

            persistentDirs = {
                caddy = "/var/lib/caddy";
            };

            secrets = [ "caddy/cloudflare_api_key" ];

            forwardedPorts = {
                tcp = [
                    80
                    443
                ];
                udp = [ 443 ];
            };
        };

        systemd.services."container@caddy".serviceConfig = {
            MemorySwapMax = 0;
            MemoryLow = "1500M";
        };
    };
}
