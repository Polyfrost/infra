# PolyHelper v2 (https://github.com/Kathund/PolyHelper), runs next to the v1 bot in ../polyhelper
#
# The bot rewrites its own config.json (config migrations, auto-created channels) and exits to
# restart, so it lives on disk. On every start, the settings below are merged over it (or over the
# upstream config.example.json on the first start), so they always win while anything not set here,
# like the auto-created channels, is kept from the bot's own copy.
#
# Requires the sops secrets polyhelper-v2/{discord_token,anthropic_api_key,github_token,bridge_token,client_secret}.
# The staff website is served at support.polyfrost.org through nginx.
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
        "polyhelper-v2/bridge_token" = { };
        "polyhelper-v2/client_secret" = { };
    };

    # See docs/config.schema.json upstream for all options
    sops.templates."polyhelper-v2/config.json".content = builtins.toJSON {
        # Always wins over the bot's own copy, so bump it together with the settings below when upstream does.
        # If a migration changes a setting that's still here, the bot will restart in a loop
        configVersion = 10;
        discord = {
            token = config.sops.placeholder."polyhelper-v2/discord_token";
            serverId = "822066990423605249";
            roles = {
                polyfrostTeam = "982578079673245726";
                moderator = "822070886223052841";
                support = "997376364460114001";
                superContributor = "698623223872356413";
                betaTesterPing = "1569917434238861332";
            };
            # Pinned to the existing channels. Anything set here can't be overwritten by the bot.
            channels = {
                errorLog = "1562714687861432381";
                ticketLogs = "1570299816083329157";
                botLogs = "1225178336532369598";
                sparkAnalysis = "1564271932814401556";
            };
            categories.betaTesters = "1262484948313702511";
        };
        sparkAnalysis = {
            enabled = true;
            anthropicApiKey = config.sops.placeholder."polyhelper-v2/anthropic_api_key";
            githubToken = config.sops.placeholder."polyhelper-v2/github_token";
        };
        modmail = {
            enabled = true;
            guildId = "1002229552921202759";
            channelId = "1579521396780966030";
            pingRoleId = "1579526495611650100";
            maxUploadMB = 10;
            attachmentsLocation = "./data/modmail";
            attachmentsMaxMB = 500;
            polyplus = {
                enabled = false;
                apiUrl = "https://plus.polyfrost.org";
                bridgeToken = config.sops.placeholder."polyhelper-v2/bridge_token";
            };
        };
        web = {
            enabled = true;
            # Proxied by nginx from support.polyfrost.org
            port = 8080;
            publicUrl = "https://support.polyfrost.org";
            maxUploadMB = 100;
            clientSecret = config.sops.placeholder."polyhelper-v2/client_secret";
        };
    };

    # Back up its sqlite database & logs together with the v1 bot
    services.restic.backups.polyhelper.paths = [ "/var/lib/containers-persistent/polyhelper-v2/data" ];
}
