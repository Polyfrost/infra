# Staging services & the (upcoming) Discord bot, on the old Hetzner Cloud VPS
{
    imports = [
        ../common

        { facter.reportPath = ./facter.json; }
        { disko.devices.disk.main.device = "/dev/sda"; }

        ./config/networking.nix
        ./config/services
    ];
}
