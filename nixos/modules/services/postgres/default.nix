{ config, lib, ... }:
let
    cfg = config.custom.services.postgres;
in
{
    options.custom.services.postgres.databases = lib.mkOption {
        description = ''
            Databases to create in the postgres container. The name is used for both the database and its
            owning user, and the value is the IPv6 address trusted to connect as that user without a password.
            The container is only created when this is non-empty.
        '';
        default = { };
        type = lib.types.attrsOf lib.types.str;
    };

    config = lib.mkIf (cfg.databases != { }) {
        custom.nixos-containers.containers.postgres = {
            config = ./container.nix;

            specialArgs = { inherit (cfg) databases; };

            persistentDirs = {
                postgres = config.containers.postgres.config.services.postgresql.dataDir;
            };
        };
    };
}
