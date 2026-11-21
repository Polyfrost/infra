# PolyHelper v2 (https://github.com/Kathund/PolyHelper), runs next to the v1 bot in ../polyhelper
#
# The bot rewrites its own config.json (config migrations, auto-created channels) and exits to
# restart, so it lives on disk. On every start, the settings below are merged over it (or over the
# upstream config.example.json on the first start), so they always win while anything not set here,
# like the configVersion and auto-created channels, is kept from the bot's own copy.
#
# Requires the sops secrets polyhelper-v2/{discord_token,anthropic_api_key,github_token}.
{ config, ... }:
{
    custom.nixos-containers.containers.polyhelper-v2 = {
        config = ./container.nix;

        secrets = [ "polyhelper-v2/config.json" ];

        persistentDirs.polyhelper-v2 = "/var/lib/private/polyhelper-v2";
    };

    sops.secrets = {
        "polyhelper-v2/discord_token" = { };
        "polyhelper-v2/anthropic_api_key" = { };
        "polyhelper-v2/github_token" = { };
    };

    # See docs/config.schema.json upstream for all options
    sops.templates."polyhelper-v2/config.json".content = builtins.toJSON {
        discord = {
            token = config.sops.placeholder."polyhelper-v2/discord_token";
            serverId = throw "polyhelper-v2: set discord.serverId";
            roles = {
                polyfrostTeam = throw "polyhelper-v2: set discord.roles.polyfrostTeam";
                moderator = throw "polyhelper-v2: set discord.roles.moderator";
                support = throw "polyhelper-v2: set discord.roles.support";
                superContributor = throw "polyhelper-v2: set discord.roles.superContributor";
                devAccess = throw "polyhelper-v2: set discord.roles.devAccess";
                testerPing = throw "polyhelper-v2: set discord.roles.testerPing";
            };
            # The other channels (errorLog, ticketLogs, botLogs, sparkAnalysis) are created by the bot
            # when unset. Only set them here to pin existing ones, as anything set here can't be overwritten.
            channels.testersChat = throw "polyhelper-v2: set discord.channels.testersChat";
        };
        sparkAnalysis = {
            enabled = true;
            anthropicApiKey = config.sops.placeholder."polyhelper-v2/anthropic_api_key";
            githubToken = config.sops.placeholder."polyhelper-v2/github_token";
        };
    };

    # Back up its sqlite database & logs together with the v1 bot
    services.restic.backups.polyhelper.paths = [ "/var/lib/containers-persistent/polyhelper-v2/data" ];
}
