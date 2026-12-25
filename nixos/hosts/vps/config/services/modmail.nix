# Requires the sops secrets modmail/{discord/token_1,plus_api_token}
# and the pointer model files in /var/lib/containers-persistent/modmail-pointer-model
{
    custom.services.modmail.instances."modmail" = {
        flakeInput = "modmail";

        environment = {
            PLUS_API_URL = "https://plus.polyfrost.org";
            GUILD_ID = "822066990423605249";
        };
    };
}
