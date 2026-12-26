{ config, ... }: {
    custom.nixos-containers.containers.excalidraw = {
        config = ./container.nix;

        secrets = [
            "backups/sftp/private_key"
            "backups/sftp/known_hosts"
            # Forgejo is gone, so nothing else uses its password
            "backups/passwords/restic/forgejo"
            {
                sops = "backups/restic/repositories/excalidraw";
                systemd = "restic.repository";
            }
        ];

        # Rooms, share links and their images, all encrypted by the browser, and the shared board's key
        persistentDirs.excalidraw = "/var/lib/excalidraw";
    };

    sops.templates."backups/restic/repositories/excalidraw".content = ''
        sftp:${config.sops.placeholder."backups/sftp/user"}@${
            config.sops.placeholder."backups/sftp/host"
        }:restic/excalidraw
    '';
}
