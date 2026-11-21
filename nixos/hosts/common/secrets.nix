{
    sops = {
        # Shared by every host: they all decrypt with the same host age key
        defaultSopsFile = ../vps/sops.yaml;
        defaultSopsFormat = "yaml";

        age.keyFile = "/var/lib/sops-nix/key.txt";
        age.generateKey = false;

        secrets = {
            "caddy/cloudflare_api_key" = { };
            "tailscale/oauth_key" = { };

            "users/ty/password_hash" = {
                neededForUsers = true;
            };
        };
    };

    # Ensure restrictive permissions on the keyfile
    systemd.tmpfiles.settings."10-sops-nix" = {
        "/var/lib/sops-nix"."d" = {
            user = "root";
            group = "root";
            mode = "700";
        };

        "/var/lib/sops-nix/key.txt"."f" = {
            user = "root";
            group = "root";
            mode = "600";
        };
    };
}
