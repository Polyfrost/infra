{ config, ... }:
let
    containerIps = config.custom.nixos-containers.networking.addresses;
in
{
    networking = {
        # Let containers access host ports conditionally
        firewall.extraInputRules = ''
            ip saddr ${containerIps.v4.containers.nginx} tcp dport 3000 accept comment "Allow nginx to access hydra"
            ip6 saddr ${containerIps.v6.containers.nginx} tcp dport 3000 accept comment "Allow nginx to access hydra"

            ip saddr ${containerIps.v4.containers.monitoring} tcp dport 9100 accept comment "Allow monitoring to access node exporter"
            ip6 saddr ${containerIps.v6.containers.monitoring} tcp dport 9100 accept comment "Allow monitoring to access node exporter"
        '';
    };
}
