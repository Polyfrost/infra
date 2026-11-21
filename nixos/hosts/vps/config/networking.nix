{
    networking.hostName = "polyfrost-vps";

    systemd.network.networks."10-ethernet" = {
        # netcup hands out IPv4 via DHCP; IPv6 is static (below)
        networkConfig.DHCP = "ipv4";

        # netcup /64 from the SCP; netcup's IPv6 gateway is always fe80::1
        address = [ "2a0a:4cc0:2000:f99b::1/64" ];
        gateway = [ "fe80::1" ];
    };
}
