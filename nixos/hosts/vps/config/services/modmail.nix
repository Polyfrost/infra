# Requires the sops secrets modmail/{discord/token_1,discord/token_2,discord/token_3,plus_api_token}
# and the pointer model files in /var/lib/containers-persistent/modmail-pointer-model
{
    custom.services.modmail.instances."modmail" = {
        # Off until plus prod has the support bridge (not in v1.18.0) and the secrets are in sops
        enable = false;

        environment = {
            PLUS_API_URL = "https://plus.polyfrost.org";
            GUILD_ID = "822066990423605249";
        };
    };
}
