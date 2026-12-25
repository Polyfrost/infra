# Support agent (https://github.com/Polyfrost/support-agent): the worker that answers support tickets. It
# follows plus' agent event stream and runs each turn through plus' MCP server and the Claude API.
{ config, lib, ... }:
let
    instances = lib.filterAttrs (_: instance: instance.enable or true) config.custom.services.support-agent.instances;

    # Environment variable -> sops secret (under the instance's name) for each instance's secrets.env
    secretEnv = {
        # plus API token with the support_agent scope
        SUPPORT_AGENT_TOKEN = "token";
        # Claude API keys as key_ref=key, the same key_refs as plus' SUPPORT_ANTHROPIC_KEYS
        SUPPORT_AGENT_KEYS = "anthropic_keys";
    };
in
{
    options.custom.services.support-agent.instances = lib.mkOption {
        description = ''
            Support agent instances, keyed by container name (which is also the prefix of its secrets in sops).
            Each takes `flakeInput`, `environment` (SUPPORT_AGENT_BACKEND_URL, ...) and an optional `enable` (default true).
        '';
        default = { };
        type = lib.types.attrsOf lib.types.attrs;
    };

    config = {
        custom.nixos-containers.containers = lib.mapAttrs (name: instance: {
            config = ./container.nix;

            secrets = [ "${name}/secrets.env" ];

            # Personas (personas.json and the example replies it points to) hold player text, so they're copied by
            # hand to /var/lib/containers-persistent/${name}-personas on the host
            persistentDirs."${name}-personas" = "/var/lib/support-agent-personas";
            # The container root is a tmpfs, so repo clones would fill the host's memory. This is where systemd puts
            # the CacheDirectory of a DynamicUser service
            persistentDirs."${name}-cache" = "/var/cache/private/support-agent";

            specialArgs.supportAgentInstance = instance // {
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
