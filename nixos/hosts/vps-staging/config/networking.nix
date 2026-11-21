{
    pkgs,
    lib,
    config,
    ...
}:
{
    networking.hostName = "polyfrost-vps-staging";

    # Default to no DHCP, the drop-in written below enables it if necessary
    systemd.network.networks."10-ethernet".networkConfig.DHCP = "no";

    systemd.services.systemd-networkd-hetzner-cloud-setup = {
        description = "Gets network configuration from Hetzner's metadata API and setups up networking";
        wantedBy = [ "multi-user.target" ];

        # This would be much easier if hetzner just supported router advertisements but here we are
        script = ''
            # Wait for the carrier (necessary for hetzner metadata api via link local)
            ${config.systemd.package}/lib/systemd/systemd-networkd-wait-online --operational-state=carrier --ipv4

            # Write drop-in where networkd expects it
            mkdir -p /etc/systemd/network/10-ethernet.network.d
            GENERATED_DROPIN=$(${lib.getExe pkgs.nushell} ${./gen-networkd.nu})
            if [ $? -eq 0 ]; then
                # If success, write generated file and reload networking
                echo "$GENERATED_DROPIN" > /etc/systemd/network/10-ethernet.network.d/hetzner.conf
                networkctl reload
            else
                # If failure, write a replacement fallback "use DHCP" config and use that
                echo -e "[Network]\nDHCP=yes" > /etc/systemd/network/10-ethernet.network.d/hetzner.conf
                networkctl reload
                exit 1 # Ensure failure is noticed
            fi
        '';
    };
}
