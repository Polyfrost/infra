{
    imports = [
        ./certificates.nix
        ./modmail.nix
        ./nginx.nix
        ./plus.nix
        ./plus-website.nix
        ./support-agent.nix
    ];

    custom.nixos-containers.networking = {
        ipAllocations = [
            # All new allocations should go to the end.
            # If any indexes change, the container IPs will also change.
            "nginx"
            "postgres"
            "plus-staging"
            "plus-website-staging"
            "modmail-staging"
            "support-agent-staging"
        ];

        # Must not overlap with the vps' subnets, as both are advertised to the tailnet
        v4.cidr = "172.25.1.0/24";
        v6 = {
            ulaPrefix = "fd06:f707:1303::/48";
            subnetId = 1;
        };
    };
}
