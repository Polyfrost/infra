{
    custom.nixos-containers.networking = {
        ipAllocations = [
            # All new allocations should go to the end.
            # If any indexes change, the container IPs will also change.
            "nginx"
            "postgres"
            "reposilite"
            "backend-legacy"
            "backend"
            "ursa-minor-hytils"
            "ursa-minor-dsm"
            "ursa-minor-pss"
            "monitoring"
            "website"
            "vector"
            "forgejo" # unused
            "dex" # unused
            "plus"
            "plus-staging" # moved to vps-staging
            "plus-website"
            "plus-website-staging" # moved to vps-staging
            "website-redesign"
            "polyhelper-v2"
            "modmail"
            "support-agent"
            "excalidraw"
        ];

        v4.cidr = "172.25.0.0/24";
        v6 = {
            ulaPrefix = "fd06:f707:1303::/48";
            subnetId = 0;
        };
    };
}
