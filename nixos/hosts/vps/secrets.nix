{
    sops = {
        secrets = {
            "backups/sftp/user" = { };
            "backups/sftp/host" = { };
            "backups/sftp/known_hosts" = { };
            "backups/sftp/private_key" = { };
            "backups/passwords/restic/reposilite" = { };
            "backups/passwords/restic/polyhelper" = { };
            "backups/passwords/restic/forgejo" = { };
            "backups/passwords/pgbackrest" = { };

            "ursa/secret" = { };
            # Individual ursa/tokens/${name} secrets are in ./config/services/ursa/default.nix

            "website/github_pat" = { };

            "hydra/github_webhook_secret" = { };

            "vector/maxmind_license_key" = { };

            "tailscale/testing_oauth_key" = { };

            "grafana/secret_key" = { };
            "grafana/smtp/address" = { };
            "grafana/smtp/user" = { };
            "grafana/smtp/host" = { };
            "grafana/smtp/password" = { };
        };
    };
}
