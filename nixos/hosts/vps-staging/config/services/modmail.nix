# Requires the sops secrets modmail-staging/{discord/token_1,plus_api_token}
# and the pointer model files in /var/lib/containers-persistent/modmail-staging-pointer-model
{
    custom.services.modmail.instances."modmail-staging" = {
        flakeInput = "modmail-staging";

        environment = {
            PLUS_API_URL = "https://plus-staging.polyfrost.org";
            GUILD_ID = "1002229552921202759";
        };
    };
}
