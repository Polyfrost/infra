{ config, lib, ... }:
let
    instances = config.custom.services.plus.instances;
    ips = config.custom.nixos-containers.networking.addresses;

    # Environment variable -> sops secret (under the instance's name) for each instance's secrets.env
    secretEnv = {
        ADMIN_PASSWORD = "admin_password";
        PAYNOW_API_KEY = "paynow/api_key";
        PAYNOW_WEBHOOK_SECRET = "paynow/webhook_secret";
        S3_BUCKET_ENDPOINT = "s3/endpoint";
        AWS_ACCESS_KEY_ID = "s3/access_key_id";
        AWS_SECRET_ACCESS_KEY = "s3/access_key_secret";
        DISCORD_CLIENT_ID = "discord/client_id";
        DISCORD_CLIENT_SECRET = "discord/client_secret";
        EOS_TRUSTED_CLIENT_ID = "eos/trusted_client_id";
        EOS_TRUSTED_CLIENT_SECRET = "eos/trusted_client_secret";
        EOS_DEPLOYMENT_ID = "eos/deployment_id";
        # One line, with each newline written as \\n: systemd drops a single backslash from EnvironmentFile values
        GITHUB_APP_PRIVATE_KEY = "github/app_private_key";
        GITHUB_WEBHOOK_SECRET = "github/webhook_secret";
        # Signs login tokens. Without it every restart logs everyone out
        TOKEN_KEY = "token_key";
        # Also encrypts group messages, so every instance needs it, support system or not
        MESSAGE_ENCRYPTION_KEYS = "support/message_encryption_keys";
    };
    # Only for instances with `support = true`, so others never hold the Anthropic or web push keys
    supportSecretEnv = {
        SUPPORT_ANTHROPIC_KEYS = "support/anthropic_keys";
        SUPPORT_ANTHROPIC_ADMIN_KEYS = "support/anthropic_admin_keys";
        SUPPORT_VAPID_PRIVATE_KEY = "support/vapid_private_key";
    };
    secretEnvOf = instance: secretEnv // lib.optionalAttrs (instance.support or false) supportSecretEnv;
in
{
    options.custom.services.plus.instances = lib.mkOption {
        description = ''
            Plus backend instances, keyed by container name (which is also the subdomain and the prefix of
            its secrets). Each gets its own container and database in the postgres container. Set
            `support = true` to run the support system (SUPPORT_ENABLED) and hand it its secrets; it is off
            otherwise.
            Set `exports = true` to build player data exports (needs a plus version with `export-worker`).
            Set `retention = true` to delete old personal data once a month (needs `enforce-retention`).
        '';
        default = { };
        type = lib.types.attrsOf lib.types.attrs;
    };

    config = {
        custom.nixos-containers.containers = lib.mapAttrs (name: instance: {
            config = ./container.nix;

            secrets = [ "${name}/secrets.env" ];

            dependencies = [ "container@postgres.service" ];

            # Admin-panel settings.json, which would otherwise be lost as containers are ephemeral
            persistentDirs.${name} = "/var/lib/private/plus";

            specialArgs.plusInstance = instance // {
                inherit name;
            };
        }) instances;

        custom.services.postgres.databases = lib.mapAttrs (name: _: ips.v6.containers.${name}) instances;

        sops.secrets = lib.mkMerge (
            lib.mapAttrsToList (
                name: instance:
                lib.genAttrs (builtins.map (secret: "${name}/${secret}") (
                    builtins.attrValues (secretEnvOf instance)
                )) (_: { })
            ) instances
        );

        sops.templates = lib.mapAttrs' (
            name: instance:
            lib.nameValuePair "${name}/secrets.env" {
                # The container only copies its credentials when it starts
                restartUnits = [ "container@${name}.service" ];
                content = lib.generators.toKeyValue { } (
                    builtins.mapAttrs (_: secret: config.sops.placeholder."${name}/${secret}") (secretEnvOf instance)
                );
            }
        ) instances;
    };
}
