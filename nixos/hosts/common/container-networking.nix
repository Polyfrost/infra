{ config, lib, ... }:
let
    containerIps = config.custom.nixos-containers.networking.addresses;
in
{
    systemd.network = {
        networks."50-bridge" = {
            matchConfig.Name = "br0";

            addresses = [
                { Address = "${containerIps.v4.host}/24"; }
                { Address = "${containerIps.v6.host}/64"; }
            ];

            networkConfig = {
                DHCP = "no";
                IPMasquerade = "both";
                LLDP = "yes";
                EmitLLDP = "customer-bridge";
            };

            linkConfig = {
                RequiredForOnline = "yes";
                RequiredFamilyForOnline = "both";
            };
        };

        netdevs."50-bridge" = {
            netdevConfig = {
                Kind = "bridge";
                Name = "br0";
            };
        };
    };

    networking = {
        # Add IPv6 entries for the container aliases, NixOS/nixpkgs#427380
        hosts = lib.mapAttrs' (container: ip: {
            name = ip;
            value = [ "${container}.containers" ];
        }) containerIps.v6.containers;
    };

    services.tailscale = {
        custom.advertiseRoutes = [
            containerIps.v4.cidr
            containerIps.v6.cidr
        ];
        extraSetFlags = [
            "--snat-subnet-routes=true" # Fix bridge subnet routing
        ];
    };
}
