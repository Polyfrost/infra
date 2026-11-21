{
    imports = [
        ../common
        ./secrets.nix

        { facter.reportPath = ./facter.json; }
        { disko.devices.disk.main.device = "/dev/vda"; } # netcup virtio disk; check with `lsblk`

        # Include configuration for testing via QEMU
        ./virtualization.nix

        ## Main configuration entrypoint
        ./config
    ];
}
