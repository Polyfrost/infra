{
    custom.services.plus.instances = {
        # Staging instance
        "plus-staging" = {
            flakeInput = "plus-staging";

            environment = {
                S3_BUCKET_NAME = "plus-staging";
				ONECLIENT_SYNC_BUCKET = "plus-staging-user-data";
                CORS_ORIGINS = builtins.concatStringsSep "," [
                    "https://plus-admin-staging.polyfrost.org"
                    "https://plus-admin.polyfrost.org"
                    "http://localhost:3000"
                    "https://store-staging.polyfrost.org"
                ];
                PAYNOW_STORE_ID = "602461709705154560";
                PAYNOW_RETURN_URL = "https://store-staging.polyfrost.org/checkout/success";
                PAYNOW_CANCEL_URL = "https://store-staging.polyfrost.org/checkout/cancel";
                S3_PUBLIC_URL = "https://plus-staging.r2.polyfrost.org";
                DISCORD_REDIRECT_URI = "https://plus-staging.polyfrost.org/account/links/discord/callback";
                DASHBOARD_ORIGINS = builtins.concatStringsSep "," [
	                "https://plus-admin-staging.polyfrost.org"
	                "https://plus-admin.polyfrost.org"
	            ];
            };
        };
    };
}
