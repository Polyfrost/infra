{
    custom.services.plus.instances = {
        # Production instance
        "plus" = {
            flakeInput = "plus";

            environment = {
                S3_BUCKET_NAME = "plus";
				ONECLIENT_SYNC_BUCKET = "plus-user-data";
                CORS_ORIGINS = builtins.concatStringsSep "," [
                    "https://plus-admin.polyfrost.org"
                    "http://localhost:3000"
                    "https://store.polyfrost.org"
                ];
                PAYNOW_STORE_ID = "593560962137595904";
                PAYNOW_RETURN_URL = "https://store.polyfrost.org/checkout/success";
                PAYNOW_CANCEL_URL = "https://store.polyfrost.org/checkout/cancel";
                S3_PUBLIC_URL = "https://plus.r2.polyfrost.org";
                DISCORD_REDIRECT_URI = "https://plus.polyfrost.org/account/links/discord/callback";
                DASHBOARD_ORIGINS = "https://plus-admin.polyfrost.org";
                RUST_LOG = "info,sqlx=warn,sqlx::pool::acquire=error";
                # Prod has no message encryption key yet (its sops secret is empty), and without this plus
                # refuses to start. Messages stay plain text, as before v1.19.0
                MESSAGE_ENCRYPTION_ALLOW_PLAINTEXT = "1";
            };
        };
    };
}
