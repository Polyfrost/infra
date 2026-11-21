{ config, ... }:
let
    ips = config.custom.nixos-containers.networking.addresses;
in
{
    # Plus databases are added by the plus module
    custom.services.postgres.databases = {
        "grafana" = ips.v6.containers.monitoring;
        "reposilite" = ips.v6.containers.reposilite;
        "forgejo" = ips.v6.containers.forgejo;
        "dex" = ips.v6.containers.dex;
        "hydra" = ips.v6.host;
    };

    custom.nixos-containers.containers.postgres.secrets = [
        "backups/sftp/private_key"
        "backups/sftp/known_hosts"
        "backups/passwords/pgbackrest"
    ];
}
