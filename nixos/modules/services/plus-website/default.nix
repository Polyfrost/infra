{ config, lib, ... }:
{
    options.custom.services.plus-website.instances = lib.mkOption {
        description = "Plus store frontend instances, keyed by container name";
        default = { };
        type = lib.types.attrsOf lib.types.attrs;
    };

    config.custom.nixos-containers.containers = lib.mapAttrs (name: instance: {
        config = ./container.nix;

        specialArgs.plusWebsiteInstance = instance // {
            inherit name;
        };
    }) config.custom.services.plus-website.instances;
}
