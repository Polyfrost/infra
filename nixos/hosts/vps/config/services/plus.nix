{
    sops.secrets."plus/support/anthropic_keys" = {
        sopsFile = ../../../common/claude-keys.yaml;
        key = "anthropic_keys";
    };

    custom.services.plus.instances = {
        # Production instance
        "plus" = {
            flakeInput = "plus";
            # Runs the support system and gets its secrets (SUPPORT_ENABLED)
            support = true;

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
                MESSAGE_ENCRYPTION_KEY_ID = "k1";
                GITHUB_APP_ID = "6134677";
                SUPPORT_PUBLIC_URL = "https://plus.polyfrost.org";
                SUPPORT_VAPID_PUBLIC_KEY = "BHc3nH7gVr7Zdg2uTnhhxKPtXirzf63KqH14mmqsv5-_wV5S592F2zJehBnZvriuCShooqVibvzS4Q6Xv9f-taw";
                # The "Polyfrost Support" bot modmail logs in as
                SUPPORT_BOT_USER_ID = "1582033854523244720";
                SUPPORT_VAPID_SUBJECT = "mailto:contact@atmofrost.org";
            };
        };
    };
}
