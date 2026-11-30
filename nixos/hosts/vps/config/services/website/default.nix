{ config, lib, ... }:
let
    instances = {
        "website" = {
            flakeInput = "website";
            serviceName = "polyfrost-website";
        };

        # Only serves /projects/oneclient{,/prism}, routed by nginx
        "website-redesign" = {
            flakeInput = "website-redesign";
            serviceName = "polyfrost-website-redesign";
        };
    };
in
{
    config = lib.mkMerge (
        [
            {
                # The two builds read the same token under different names
                sops.templates."website/secrets.env".content = lib.generators.toKeyValue { } {
                    GITHUB_PAT = config.sops.placeholder."website/github_pat";
                };

                sops.templates."website-redesign/secrets.env".content = lib.generators.toKeyValue { } {
                    GITHUB_TOKEN = config.sops.placeholder."website/github_pat";
                };
            }
        ]
        ++ lib.mapAttrsToList (name: instance: {
            custom.nixos-containers.containers.${name} = {
                config = ./container.nix;

                secrets = [ "${name}/secrets.env" ];

                specialArgs.websiteInstance = instance // {
                    inherit name;
                };
            };
        }) instances
    );
}
