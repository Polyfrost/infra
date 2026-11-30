# Staging services & the (upcoming) Discord bot, on the old Hetzner Cloud VPS
{
    imports = [
        ../common

        { facter.reportPath = ./facter.json; }
        { disko.devices.disk.main.device = "/dev/disk/by-id/scsi-0QEMU_QEMU_HARDDISK_23962388"; } # sdX names shift when volumes are attached

        ./config/networking.nix
        ./config/services
    ];
}
