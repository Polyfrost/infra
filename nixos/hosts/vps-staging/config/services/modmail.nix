# Requires the sops secrets modmail-staging/{discord/token_1,discord/token_2,discord/token_3,plus_api_token}
# and the pointer model files in /var/lib/containers-persistent/modmail-staging-pointer-model
{
    custom.services.modmail.instances."modmail-staging".environment = {
        PLUS_API_URL = "https://plus-staging.polyfrost.org";
        # TODO: the test server's ID
        GUILD_ID = "";
    };
}
