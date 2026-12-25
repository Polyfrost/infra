# Modmail (https://github.com/Polyfrost/modmail): a Discord bot bridging support DMs to plus' support system
{ config, lib, ... }:
let
    instances = lib.filterAttrs (_: instance: instance.enable or true) config.custom.services.modmail.instances;

    # Environment variable -> sops secret (under the instance's name) for each instance's secrets.env
    secretEnv = {
        # The single "Polyfrost Support" bot; it was "Polyfrost Support 1" when modmail ran three
        DISCORD_TOKEN = "discord/token_1";
        # plus API token with the support_bridge scope
        PLUS_API_TOKEN = "plus_api_token";
    };
in
{
    options.custom.services.modmail.instances = lib.mkOption {
        description = ''
            Modmail instances, keyed by container name (which is also the prefix of its secrets in sops).
            Each takes `flakeInput`, `environment` (PLUS_API_URL, GUILD_ID, ...) and an optional `enable` (default true).
        '';
        default = { };
        type = lib.types.attrsOf lib.types.attrs;
    };

    config = {
        custom.nixos-containers.containers = lib.mapAttrs (name: instance: {
            config = ./container.nix;

            secrets = [ "${name}/secrets.env" ];

            # The pointer model (model.onnx, tokenizer.json, metrics.json) is private, so it's copied by hand to
            # /var/lib/containers-persistent/${name}-pointer-model on the host
            persistentDirs."${name}-pointer-model" = "/var/lib/pointer-model";

            specialArgs.modmailInstance = instance // {
                inherit name;
            };
        }) instances;

        sops.secrets = lib.mkMerge (
            lib.mapAttrsToList (
                name: _: lib.genAttrs (builtins.map (secret: "${name}/${secret}") (builtins.attrValues secretEnv)) (_: { })
            ) instances
        );

        sops.templates = lib.mapAttrs' (
            name: _:
            lib.nameValuePair "${name}/secrets.env" {
                # The container only copies its credentials when it starts
                restartUnits = [ "container@${name}.service" ];
                content = lib.generators.toKeyValue { } (
                    builtins.mapAttrs (_: secret: config.sops.placeholder."${name}/${secret}") secretEnv
                );
            }
        ) instances;
    };
}
