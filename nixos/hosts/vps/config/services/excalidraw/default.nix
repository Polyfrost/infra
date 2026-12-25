{
    custom.nixos-containers.containers.excalidraw = {
        config = ./container.nix;

        # Rooms, share links and their images, all encrypted by the browser
        persistentDirs.excalidraw = "/var/lib/excalidraw";
    };
}
