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
	            GITHUB_APP_ID = "6211485";
	            MESSAGE_ENCRYPTION_KEY_ID = "k1";
	            SUPPORT_PUBLIC_URL = "https://plus-staging.polyfrost.org";
	            SUPPORT_VAPID_PUBLIC_KEY = "-----BEGIN PUBLIC KEY-----\nMIIBIjANBgkqhkiG9w0BAQEFAAOCAQ8AMIIBCgKCAQEA1xi40TD6xHZI1dI+ZQNa\nomHpK2zwQSh40WaSRLMSx3jnR71/vOAXq92WKUJVCE9+7bfH1Os30/KocFmvJhtm\nOpB5n3KSQVI36jKy1eDmoowLoPyfBWQ8J1uClQaNY8CHlQqrWsPEZEQvQ5PfJ44p\nnMFoia5VXVJL6hKrc2ubMItuj3a5e/hfSiq0jo5vjdVBqpFonHLab4Nqfkkr7jRy\nRb1hfjykBvunTG8/JucECWX9SHk4zP9xg4+yo35P63OurzRmfr6hJkUkxgMqKBEI\n0gfRZF27yT1Xb8xxkzrFDs6OZ+U/SK8pWIkQIuRsCunwNnJKowbG1dgr3ab8UKTe\nnwIDAQAB\n-----END PUBLIC KEY-----\n";
				SUPPORT_VAPID_SUBJECT = "mailto:contact@atmofrost.org";
				SUPPORT_BOT_USER_IDS = "1582034545883095322,1582040066748850290,1582040420433788980";
				#SUPPORT_SCREENING_MODEL = "";
				#SUPPORT_AUDIT_MODEL = "";
				#MCP_CONSENT_URL = "";
				#MCP_REDIRECT_ALLOWLIST = "";
            };
        };
    };
}
